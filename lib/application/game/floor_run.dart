// application 계층: 1층 한 판 진행
//
// domain의 규칙(등불, 영혼, 지도, 방 모양, 적, 제단)을 엮어서
// "매 프레임 무슨 일이 일어나는지"를 정해요. Flame을 모르는 순수 Dart라서
// 화면 없이도 테스트할 수 있어요. 화면은 이 상태를 읽어서 그리기만 해요.
//
// 데모 1층 흐름: 무기방 → 묘지 방·보물방·올빼미 상점방·함정 방·짙은 안개 방 → 보스방(그을음 쥐 왕) → 제단 → 계단
import 'dart:math';

import '../../domain/audio/sound.dart';
import '../../domain/game/altar.dart';
import '../../domain/game/character.dart';
import '../../domain/game/enemy.dart';
import '../../domain/game/room_decor.dart';
import '../../domain/game/floor_map.dart';
import '../../domain/game/geometry.dart';
import '../../domain/game/lantern.dart';
import '../../domain/game/luck.dart';
import '../../domain/game/owl_figurine.dart';
import '../../domain/game/room_layout.dart';
import '../../domain/game/relic.dart';
import '../../domain/game/run_summary.dart';
import '../../domain/game/weapon_info.dart';
import '../../domain/game/souls.dart';
import '../../domain/game/special_rooms.dart';
import '../../domain/game/tuning.dart';
import '../../domain/game/weapon.dart';
import 'game_input.dart';

/// weaponSelect: 1층 무기방(지도 밖)에서 무기를 고르는 화면(12/23 시안님 스케치). [진행]을 누르면 playing.
enum RunPhase { weaponSelect, playing, altarMenu, shopMenu, dead, cleared }

/// 특수키로 쓸 수 있는 물건.
enum Interactable { pedestal, altar, chest, spring, owl, bat }

/// 특수키가 지금 하는 일. 버튼 아이콘도 이걸 따라 바뀌어요.
enum SpecialAction { talk, select, dodge }

class Player {
  static const double radius = 5;

  Vec pos;
  Vec facing = const Vec(0, 1);
  Weapon weapon;
  double attackCooldown = 0;
  double swingTimer = 0; // 휘두르는 모습을 보여 줄 남은 시간
  double swingAngle = 0;
  double sidestepTimer = 0;
  Vec sidestepDir = Vec.zero;
  double sidestepCooldown = 0;
  Vec knock = Vec.zero;

  /// 아이템을 머리 위로 드는 포즈의 남은 시간(이 동안은 잠깐 멈춰요).
  double pickupTimer = 0;
  PickupShow? pickupShow;

  Player(this.pos, this.weapon);

  bool get isSidestepping => sidestepTimer > 0;
  bool get isPickingUp => pickupTimer > 0;
}

/// 머리 위로 드는 물건의 종류(그림만 달라요).
enum PickupShow { relic, weapon, oil, ash, soul }

class Projectile {
  Vec pos;
  final Vec velocity;
  double travelLeft;
  final double damage;

  /// 활 화살이면 true(불꽃 대신 화살 그림으로 그려요, 12/23)
  final bool arrow;

  /// 맞은 적 둘레에 주는 피해(스태프만, 0이면 없음)
  final double splash;

  Projectile(this.pos, this.velocity, this.travelLeft, this.damage, {this.arrow = false, this.splash = 0});
}

class Puddle {
  static const double smallRadius = 6, bigRadius = 12;
  final Vec pos;
  double ttl;

  /// 촛농 거인이 내려쳐서 생긴 큰 웅덩이(12/24)
  final bool big;
  final double maxTtl;
  Puddle(this.pos, this.ttl, {this.big = false}) : maxTtl = ttl;
  double get radius => big ? bigRadius : smallRadius;
}

/// 해골 파수꾼이 던진 뼈(12/24). 벽이나 주인공에 닿으면 부서져요.
class Bone {
  Vec pos;
  final Vec velocity;
  double travelLeft;
  double age = 0;

  /// 촛농 거인이 던진 촛농 덩이면 true(떨어진 곳에 웅덩이가 생겨요)
  final bool glob;
  Bone(this.pos, this.velocity, this.travelLeft, {this.glob = false});
}

enum DropKind { oil, ash, soulShard }

class Drop {
  final DropKind kind;
  Vec pos;
  final int amount;
  Drop(this.kind, this.pos, this.amount);
}

/// 잠깐 보였다 사라지는 효과(12/20 잼민이 전투 효과). 그림만 달라요.
enum EffectKind { hit, smoke, boneBreak, globSplat }

class Effect {
  static const double hitTime = 0.18;
  static const double smokeTime = 0.36;
  final EffectKind kind;
  final Vec pos;
  double age = 0;
  Effect(this.kind, this.pos);
  double get life => kind == EffectKind.hit ? hitTime : smokeTime;

  /// 0(막 생김) ~ 1(곧 사라짐)
  double get progress => (age / life).clamp(0, 1).toDouble();
}

class FloatingText {
  final String text;
  Vec pos;
  double ttl;
  FloatingText(this.text, this.pos, {this.ttl = 0.8});
}

class FloorRun implements EnemyWorld {
  final Character character;

  /// 지금 층의 지도. 계단으로 내려가면 새 지도로 바꿔요(12/23 2층).
  FloorMap map;

  /// 지금 몇 층인지(1부터)
  int floor = 1;

  /// 이 판의 마지막 층. 이 층의 계단에 들어가면 끝("데모 끝" 화면)이에요.
  int lastFloor = 1;
  @override
  final Random rng;
  final Lantern lantern = Lantern();
  final Souls souls;
  final void Function(int amount)? onAshOffered;

  late Player player;
  late RoomNode room;
  late RoomLayout layout;
  final List<Enemy> enemies = [];
  final List<Projectile> projectiles = [];
  final List<Puddle> puddles = [];
  final List<Bone> bones = [];
  final List<Drop> drops = [];
  final List<FloatingText> texts = [];
  final List<Effect> effects = [];

  /// 이번 프레임에 난 소리(12/21). 화면(WickGame)이 꺼내서 틀고 비워요.
  /// 게임 규칙은 소리를 직접 틀지 않고 "무슨 일이 있었는지"만 쌓아요.
  final List<Sfx> sounds = [];

  /// 지금 깔려야 할 배경음: 보스가 살아 있는 보스방이면 보스 곡, 아니면 던전 곡.
  Bgm get bgm => switch (room.type) {
        RoomType.boss when bossAlive => Bgm.boss,
        RoomType.owlShop => Bgm.shop,
        RoomType.treasure => Bgm.treasure,
        _ => Bgm.dungeon,
      };
  final Set<Trait> traits = {};

  Weapon? pedestalWeapon;

  /// 무기 선택 화면에서 고를 수 있는 무기(12/23)
  List<Weapon> weaponChoices = const [];

  /// 무기 선택 화면에서 무기를 바꿔 들어요. 고르는 동안만 돼요.
  bool chooseWeapon(Weapon w) {
    if (phase != RunPhase.weaponSelect || !weaponChoices.contains(w)) return false;
    player.weapon = w;
    sounds.add(Sfx.pickup);
    return true;
  }

  /// [진행]: 무기방 문을 지나 1층 바둑판 한가운데 빈 시작 방에서 시작해요.
  void startWithWeapon() {
    if (phase != RunPhase.weaponSelect) return;
    phase = RunPhase.playing;
    sounds.add(Sfx.doorsOpen);
    _enterRoom(map.start, null);
    floorBannerAt = elapsed;
  }

  /// 층 안내 판("1층", "2층")을 띄운 때(elapsed). 화면 위 가운데에 잠깐 보여요(잼민이 판, 12/24).
  double? floorBannerAt;

  /// 층 안내 판이 보이는 시간(초)
  static const double floorBannerSeconds = 2.6;

  /// 1층 무기방: 지도 밖 시작 화면이에요(맵 구조 결정 12/19). 미니맵에 안 나오고,
  /// 출구(위쪽 문) 하나로 바둑판 한가운데의 빈 시작 방에 들어가요.
  final RoomNode weaponRoom = RoomNode(const Cell(-1, -1), RoomType.weapon)..doors.add(Dir.up);

  /// 지금 방이 바둑판(미니맵) 안의 방인지.
  bool get onMap => room != weaponRoom;
  Altar? altar;
  Vec? altarPos;
  int ashCarried = 0;

  /// 이번 판에 모은 유물.
  final Set<Relic> relics = {};

  /// 상점 창에서 올빼미가 지금 하는 말. null이면 기본 인사를 보여 줘요.
  String? owlLine;

  /// 이번 판에 한 번이라도 눌러 본 카운터 피규어.
  final Set<OwlFigurine> _figurinesSeen = {};

  /// 피규어 대사 고르기용. 게임 흐름(rng)과 따로 두어서 눌러도 지도·보상이 안 바뀌어요.
  final Random _chatRng = Random();

  /// 마지막으로 얻은 유물(화면에 설명을 잠깐 보여 줄 때 써요).
  Relic? lastRelic;

  /// 유물이 바꾸는 이동속도·재 배율.
  final RelicBoosts boosts = RelicBoosts();

  /// 재 배율로 생긴 소수점 부분(예: 1.2개 중 0.2)을 모아 뒀다가 1이 되면 줘요.
  double _ashFraction = 0;
  int ashLostOnDeath = 0;
  RunPhase phase = RunPhase.playing;
  bool doorsOpen = true;
  double soulHoldProgress = 0; // 0~1
  bool _soulNeedsRelease = false;
  double elapsed = 0;

  /// 쓰러뜨린 적 수(보스 포함). "데모 끝" 화면에 보여 줘요.
  int kills = 0;

  // 함정 방: 무너지는 바닥(칸 번호 → 남은 시간)과 구멍(칸 번호 → 다시 메워질 때까지)
  final Map<int, double> cracking = {};
  final Map<int, double> pits = {};
  Vec _lastSafePos = Vec.zero;
  Vec? _lastKillPos; // 마지막으로 쓰러뜨린 적 자리(방 정리 보상이 떨어지는 곳)

  FloorRun._(this.character, this.map, this.rng, this.onAshOffered) : souls = Souls(character.stats.souls);

  factory FloorRun.start({
    required int seed,
    Character character = Character.retriever,
    void Function(int amount)? onAshOffered,
    // 12/23: 게임 화면은 무기 선택 화면으로 시작해요(true). 규칙 시험은 받침대가 있는 예전 무기방으로 바로 시작해요.
    bool weaponSelect = false,
    int lastFloor = 1,
  }) {
    final map = FloorGenerator.generate(seed: seed);
    final run = FloorRun._(character, map, Random(seed), onAshOffered)..lastFloor = lastFloor;
    run.player = Player(Vec.zero, character.startWeapon);
    if (weaponSelect) {
      // 12/23: 무기방 받침대 대신 무기 선택 화면에서 골라요(시안님 스케치).
      run.weaponChoices = WeaponInfo.choicesFor(character, Random(seed ^ 0x5eed));
    } else {
      run.pedestalWeapon = character.weaponRoomOffer;
    }
    run.guardReady = character.blocksFirstHit;
    run._enterRoom(run.weaponRoom, null);
    if (weaponSelect) {
      // 선택 화면 오른쪽에 주인공이 보이게, 방 오른쪽에 세워 둬요.
      run.player.pos = Vec(run.layout.pixelWidth * 0.68, run.layout.pixelHeight * 0.58);
      run.player.facing = const Vec(0, 1);
      run.phase = RunPhase.weaponSelect;
    }
    return run;
  }

  // ───────────────────────── 읽기 전용 도우미 ─────────────────────────

  CharacterStats get stats => character.stats;

  /// 지금까지의 기록(1층을 깨면 "데모 끝" 화면에 보여 줘요)
  RunSummary get summary => RunSummary(
        character: character,
        seconds: elapsed,
        kills: kills,
        soulsLeft: souls.current,
        soulsMax: souls.max,
        ashOffered: altar?.ashOffered ?? 0,
        relics: relics.toList(),
        traits: traits.toList(),
      );

  double get attackInterval => stats.attackInterval * player.weapon.intervalMultiplier;
  double get attackDamage => stats.attack * player.weapon.damageMultiplier;

  bool get flameAvailable => player.weapon.allowsFlameThrow;

  double get visionRadiusPx => lantern.visionTiles * tileSize;

  // 무기 선택 화면으로 시작한 판(12/23)은 받침대가 없어요.
  Vec? get pedestalPos => room.type == RoomType.weapon && weaponChoices.isEmpty ? _featurePos : null;

  Vec get _featurePos {
    final f = RoomLayout.smallRoomFeatureTile();
    return RoomLayout.centerOf(f.x, f.y);
  }

  /// 보물방 상자 자리(아직 안 열었을 때만).
  Vec? get chestPos => room.type == RoomType.treasure && !room.lootTaken ? _featurePos : null;

  /// 올빼미 상인 자리.
  Vec? get owlPos => room.type == RoomType.owlShop ? _featurePos : null;

  /// 2층부터 올빼미 상점방 구석의 박쥐 화부(영혼 1칸 → 재)
  Vec? get batPos =>
      room.type == RoomType.owlShop && floor >= 2 ? const Vec(RoomDecor.batX, RoomDecor.batBottom - 10) : null;

  /// 박쥐 화부와 마지막으로 바꾼 때(elapsed). 영혼을 화로에 넣는 그림을 보여 줘요.
  double? batExchangeAt;

  /// 함정 방 끝 보상 자리(아직 안 받았을 때만).
  Vec? get trapLootPos {
    if (room.type != RoomType.trap || room.lootTaken || room.lootSide == 0) return null;
    final t = RoomLayout.trapLootTile(room.lootSide);
    return RoomLayout.centerOf(t.x, t.y);
  }

  /// 기름이 닳는 배율. 짙은 안개 방은 2배예요.
  double get oilDrainMultiplier => room.type == RoomType.fog ? Tuning.fogDrainMultiplier : 1;

  bool spikeUp(int x) => SpikeTimer.isUp(elapsed, x);
  int _tileKey(int x, int y) => y * layout.width + x;
  bool isPit(int x, int y) => pits.containsKey(_tileKey(x, y));
  bool isCracking(int x, int y) => cracking.containsKey(_tileKey(x, y));

  /// 계단 문이 열렸는지: 보스방에서 특성을 고르면 위쪽 벽의 계단 문이 열려요(12/21).
  bool get stairsOpen => room.type == RoomType.boss && (altar?.stairsOpen ?? false);

  /// 계단 문이 열리기 시작한 때(게임 시간). 잼민이 그림 3단계(닫힘→갈라짐→열림) 연출에 써요.
  double? stairsOpenedAt;

  /// 계단 문이 갈라지며 열리는 시간(초).
  static const double stairsOpenSeconds = 0.9;

  /// 계단 문 바로 앞 바닥(이곳에 서거나, 문 쪽으로 밀면 다음 층으로 가요).
  Vec? get stairsPos {
    if (!stairsOpen) return null;
    final t = layout.stairsDoorTile;
    return RoomLayout.centerOf(t.x, t.y + 1);
  }

  /// 이 위치가 지금 보이는지(어두운 방에서는 등불 빛 안만 보여요).
  bool isVisible(Vec p, {double margin = 0}) {
    if (!room.type.isDark) return true;
    if (p.distanceTo(player.pos) <= visionRadiusPx + margin) return true;
    final a = altarPos;
    return a != null && p.distanceTo(a) <= 1.5 * tileSize + margin;
  }

  bool _near(Vec? p) => p != null && p.distanceTo(player.pos) <= Tuning.interactTiles * tileSize;

  /// 지금 특수키로 쓸 수 있는 가까운 물건.
  Interactable? get nearbyInteractable {
    if (pedestalWeapon != null && _near(pedestalPos)) return Interactable.pedestal;
    if (altar != null && _near(altarPos)) return Interactable.altar;
    if (_near(chestPos)) return Interactable.chest;
    if (_near(trapLootPos)) {
      return room.trapLoot == TrapLoot.oilSpring ? Interactable.spring : Interactable.chest;
    }
    if (_near(owlPos)) return Interactable.owl;
    if (_near(batPos)) return Interactable.bat;
    return null;
  }

  /// 특수키가 지금 하는 일.
  /// 문이 잠긴 방(싸우는 중인 전투방·함정 방)에서는 언제나 구르기(짧은 옆걸음)예요.
  /// 문이 열려 있으면 가까운 물건에 따라 대화·선택으로 바뀌고, 아무것도 없으면 구르기예요.
  SpecialAction get specialAction {
    if (!doorsOpen) return SpecialAction.dodge;
    return switch (nearbyInteractable) {
      null => SpecialAction.dodge,
      Interactable.owl || Interactable.bat => SpecialAction.talk,
      _ => SpecialAction.select,
    };
  }

  bool get bossAlive => enemies.any((e) => e.kind.isBoss);

  Enemy? get boss {
    for (final e in enemies) {
      if (e.kind.isBoss) return e;
    }
    return null;
  }

  // ───────────────────────── 매 프레임 ─────────────────────────

  void update(double dt, GameInput input) {
    _tickTexts(dt);
    if (phase != RunPhase.playing) return;
    elapsed += dt;

    souls.tick(dt);
    if (lantern.tick(dt, drainMultiplier: oilDrainMultiplier)) _fearDamage();
    if (phase != RunPhase.playing) return;

    if (stairsOpen && stairsOpenedAt == null) {
      stairsOpenedAt = elapsed;
      sounds.add(Sfx.stairsOpen);
    }
    _updateSoulHold(dt, input);
    _updateSpecial(input);
    if (phase != RunPhase.playing) return;
    _movePlayer(dt, input);
    if (phase != RunPhase.playing) return;
    _updateTraps(dt);
    if (phase != RunPhase.playing) return;
    _updateAttack(dt, input);
    _updateFlame(dt, input);

    for (final e in List.of(enemies)) {
      e.update(dt, this);
      if (e.kind.hurtsOnTouch && e.pos.distanceTo(player.pos) < e.radius + Player.radius - 1) {
        _hitPlayer(e.pos);
      }
    }
    _updateProjectiles(dt);
    _updateBones(dt);
    _removeDead();
    _updatePuddles(dt);
    _updateDrops(dt);
    _checkRoomClear();
  }

  // ───────────────────────── 이동과 방 이동 ─────────────────────────

  void _movePlayer(double dt, GameInput input) {
    final p = player;
    p.sidestepCooldown -= dt;
    var delta = Vec.zero;
    if (p.isPickingUp) {
      p.pickupTimer -= dt;
      if (p.pickupTimer <= 0) p.pickupShow = null;
    } else if (p.isSidestepping) {
      p.sidestepTimer -= dt;
      final speed = character.dodgeTiles * tileSize / Tuning.sidestepSeconds;
      delta = p.sidestepDir * (speed * dt);
    } else {
      var m = input.move;
      if (m.length > 1) m = m.normalized;
      var speed = stats.moveTilesPerSecond * tileSize * boosts.moveScale;
      if (_onPuddle(p.pos)) speed *= 0.5; // 촛농을 밟으면 느려져요
      delta = m * (speed * dt);
      if (m.length > 0.15) p.facing = m.normalized;
    }
    if (p.knock.length > 1) {
      delta = delta + p.knock * dt;
      p.knock = p.knock * pow(0.0005, dt).toDouble();
    } else {
      p.knock = Vec.zero;
    }
    p.pos = _moveCircle(p.pos, Player.radius, delta, playerMove: true).pos;

    // 열린 문에 닿으면 옆방으로 가요.
    if (doorsOpen) {
      for (final entry in layout.doorTiles.entries) {
        if (!_touchesDoor(p.pos, entry.key, entry.value, input.move)) continue;
        if (room == weaponRoom) {
          _enterRoom(map.start, null); // 무기방 문 → 빈 시작 방 한가운데에서 시작
          floorBannerAt = elapsed;
          return;
        }
        final next = map.neighbor(room, entry.key);
        if (next != null) {
          _enterRoom(next, entry.key.opposite);
          return;
        }
      }
    }
    final s = stairsPos;
    if (s != null &&
        (s.distanceTo(p.pos) < tileSize * 0.7 || _touchesDoor(p.pos, Dir.up, layout.stairsDoorTile, input.move))) {
      if (floor < lastFloor) {
        _goDownstairs();
      } else {
        phase = RunPhase.cleared;
      }
    }
  }

  /// 계단 문 → 다음 층(12/23). 새 지도의 빈 시작 방 한가운데에서 시작해요.
  /// 무기·유물·특성·영혼·기름·들고 있는 재는 그대로 가져가요.
  void _goDownstairs() {
    floor++;
    map = FloorGenerator.generate(seed: map.seed * 31 + floor * 1013, floor: floor, rooms: Tuning.roomsFor(floor));
    altar = null;
    altarPos = null;
    stairsOpenedAt = null;
    shopRelic = null;
    shopRelicSold = false;
    guardReady = character.blocksFirstHit; // 곰 방패는 층마다 다시 생겨요(기획서)
    texts.clear(); // 1층 방에 떠 있던 글자는 지워요
    sounds.add(Sfx.stairsOpen);
    _enterRoom(map.start, null);
    floorBannerAt = elapsed;
  }

  /// 문 칸 안에 들어갔거나, 문 쪽으로 밀면서 문 옆 벽에 붙어 있으면 문으로 쳐요.
  /// (첫 테스트 후기 12/19: 문이 좁아서 딱 맞춰야만 넘어갔어요.
  ///  문 크기는 그대로 두고, 옆으로 0.9칸 어긋나도 들어가게 했어요.)
  bool _touchesDoor(Vec pos, Dir d, ({int x, int y}) t, Vec move) {
    final c = RoomLayout.centerOf(t.x, t.y);
    final along = d.dx != 0 ? (pos.x - c.x) * -d.dx : (pos.y - c.y) * -d.dy; // 문에서 방 안쪽으로 얼마나
    final side = d.dx != 0 ? (pos.y - c.y).abs() : (pos.x - c.x).abs();
    if (along < tileSize / 2 && side < tileSize / 2) return true; // 문 칸 안
    final pushing = move.x * d.dx + move.y * d.dy > 0.3;
    return pushing && along < tileSize / 2 + Player.radius + 1.5 && side < tileSize * Tuning.doorSlackTiles;
  }

  void _enterRoom(RoomNode next, Dir? fromDoor) {
    final firstVisit = !next.visited;
    room = next;
    room.visited = true;
    if (room.type == RoomType.trap && room.lootSide == 0) {
      // 들어온 문의 반대편 끝에 보상을 놓아요(위·아래 문이면 오른쪽 끝).
      room.lootSide = fromDoor == Dir.right ? -1 : 1;
      room.trapLoot = TrapLoot.roll(rng);
    }
    cracking.clear();
    pits.clear();
    final variant = (map.seed * 31 + room.cell.x * 7 + room.cell.y * 13) % 8;
    layout = RoomLayout.build(room, variant: variant);
    enemies.clear();
    projectiles.clear();
    effects.clear();
    puddles.clear();
    bones.clear();
    drops.clear();
    player.pos =
        fromDoor == null ? RoomLayout.centerOf(layout.width ~/ 2, layout.height ~/ 2 + 1) : layout.entryPoint(fromDoor);
    player.knock = Vec.zero;
    player.sidestepTimer = 0;
    player.pickupTimer = 0;
    player.pickupShow = null;
    _lastSafePos = player.pos;
    _lastKillPos = null;
    if (firstVisit && room.type == RoomType.owlShop && shopRelic == null) {
      shopRelic = Relic.roll(rng, relics);
    }
    if (firstVisit) {
      final name = switch (room.type) {
        RoomType.fog => '짙은 안개 방 · 기름이 2배로 닳아요',
        RoomType.trap => '함정 방 · 가시와 무너지는 바닥 조심',
        RoomType.treasure => '보물방',
        RoomType.owlShop => '올빼미 상점방',
        _ => null,
      };
      if (name != null) {
        texts.add(FloatingText(name, player.pos - const Vec(0, 16), ttl: 2));
      }
    }

    if (!room.cleared) {
      switch (room.type) {
        case RoomType.graveyard || RoomType.fog || RoomType.trap:
          var i = 0;
          for (final s in layout.spawnsAwayFrom(player.pos)) {
            enemies.add(Enemy(_spawnKind(s.kind, i++), RoomLayout.centerOf(s.x, s.y)));
          }
        case RoomType.boss:
          enemies.add(Enemy(
              floor >= 2 ? EnemyKind.waxGiant : EnemyKind.sootRatKing, RoomLayout.centerOf(layout.width ~/ 2, 4)));
          sounds.add(Sfx.bossRoar);
        default:
          room.cleared = true; // 적이 없는 방
      }
    }
    doorsOpen = enemies.isEmpty;
    if (room.type == RoomType.boss && altar != null) {
      altarPos = layout.center;
    } else if (room.type != RoomType.boss) {
      altarPos = null;
    }
  }

  bool _solid(int x, int y, {required bool playerMove}) {
    switch (layout.tileAt(x, y)) {
      case Tile.floor:
      case Tile.spike:
        return false;
      case Tile.crumble:
        // 구멍은 적만 막아요. 플레이어는 몸이 걸쳐도 끼지 않고, 몸 한가운데가 구멍 위로 가면 떨어져요
        // (둘째 테스트 후기 12/19: 걸친 채 바닥이 꺼지면 캐릭터가 걸렸어요).
        return isPit(x, y) && !playerMove;
      case Tile.door:
        return !(playerMove && doorsOpen);
      case Tile.wall:
      case Tile.grave:
      case Tile.pedestal:
      case Tile.chest:
      case Tile.spring:
      case Tile.owl:
        return true;
    }
  }

  /// 이 방에 놓인 장식
  List<RoomDecor> get decor => RoomDecor.forRoom(room.type, floor: floor);

  /// 칸보다 큰 물건(재단·올빼미 상인)이 막는 자리. (왼, 위, 오른, 아래) 픽셀 좌표예요.
  /// 다섯째 테스트 후기(12/20): 재단 위로 걸어 다닐 수 있었어요.
  List<(double, double, double, double)> get obstacleBoxes {
    final boxes = <(double, double, double, double)>[];
    final a = altarPos;
    if (a != null) boxes.add((a.x - 11, a.y - 3, a.x + 11, a.y + 10));
    final o = owlPos;
    if (o != null) boxes.add((o.x - 12, o.y - 6, o.x + 12, o.y + 8));
    // 상점방·보물방 장식 중 서 있는 것(선반·통·석상…)도 막아요(12/20).
    for (final d in decor) {
      if (d.solid) boxes.add(d.box);
    }
    return boxes;
  }

  static bool _overlapsBox(Vec p, double r, (double, double, double, double) b) =>
      p.x + r > b.$1 && p.x - r < b.$3 && p.y + r > b.$2 && p.y - r < b.$4;

  bool _collides(Vec p, double r, {required bool playerMove, List<(double, double, double, double)> boxes = const []}) {
    for (final b in boxes) {
      if (_overlapsBox(p, r, b)) return true;
    }
    final x0 = ((p.x - r) / tileSize).floor();
    final x1 = ((p.x + r) / tileSize).floor();
    final y0 = ((p.y - r) / tileSize).floor();
    final y1 = ((p.y + r) / tileSize).floor();
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (_solid(x, y, playerMove: playerMove)) return true;
      }
    }
    return false;
  }

  /// 벽에 부딪히면 그 방향으로는 안 움직여요(가로, 세로를 따로 확인).
  ({Vec pos, bool blocked}) _moveCircle(Vec pos, double r, Vec delta, {bool playerMove = false}) {
    final steps = max(1, (delta.length / 4).ceil());
    final step = delta * (1 / steps);
    var p = pos;
    var blocked = false;
    // 이미 겹친 물건은 빼요(재단이 몸 위에 생겨도 빠져나갈 수 있게).
    final boxes = [
      for (final b in obstacleBoxes)
        if (!_overlapsBox(pos, r, b)) b
    ];
    for (var i = 0; i < steps; i++) {
      final nx = Vec(p.x + step.x, p.y);
      if (!_collides(nx, r, playerMove: playerMove, boxes: boxes)) {
        p = nx;
      } else if (step.x != 0) {
        blocked = true;
      }
      final ny = Vec(p.x, p.y + step.y);
      if (!_collides(ny, r, playerMove: playerMove, boxes: boxes)) {
        p = ny;
      } else if (step.y != 0) {
        blocked = true;
      }
    }
    return (pos: p, blocked: blocked);
  }

  // ───────────────────────── 특수키·영혼 넣기 ─────────────────────────

  void _updateSpecial(GameInput input) {
    if (!input.takeSpecial()) return;
    switch (doorsOpen ? nearbyInteractable : null) {
      case null:
        sidestep(input.move);
      case Interactable.pedestal:
        // 받침대 무기와 들고 있던 무기를 바꿔요. 다시 누르면 되돌릴 수 있어요.
        final old = player.weapon;
        player.weapon = pedestalWeapon!;
        pedestalWeapon = old;
        _pickupPose(PickupShow.weapon);
        sounds.add(Sfx.pickup);
        texts.add(FloatingText(player.weapon.koreanName, player.pos - const Vec(0, 12)));
      case Interactable.altar:
        phase = RunPhase.altarMenu;
        sounds.add(Sfx.altarChime);
      case Interactable.chest:
        _openChest();
        sounds.add(Sfx.pickup);
      case Interactable.spring:
        lantern.fill();
        sounds.add(Sfx.oilPickup);
        room.lootTaken = true;
        texts.add(FloatingText('기름 가득', player.pos - const Vec(0, 12)));
      case Interactable.owl:
        owlLine = null;
        phase = RunPhase.shopMenu;
        sounds.add(Sfx.uiClick);
      case Interactable.bat:
        _batExchange();
    }
  }

  /// 박쥐 화부: 영혼 1칸을 화로에 넣고 재 [Tuning.batAshPerSoul]개를 받아요.
  /// 영혼이 1칸뿐이면 바꿔 주지 않아요(판이 끝나지 않게).
  void _batExchange() {
    final at = player.pos - const Vec(0, 12);
    if (souls.current <= 1) {
      texts.add(FloatingText('영혼이 하나뿐이면 못 바꿔 줘', at, ttl: 1.6));
      sounds.add(Sfx.uiClick);
      return;
    }
    souls.loseOne();
    final ash = _gainAsh(Tuning.batAshPerSoul);
    batExchangeAt = elapsed;
    texts.add(FloatingText('영혼 1 → 재 +$ash', at, ttl: 1.6));
    sounds.add(Sfx.ignite);
  }

  /// 보물방 상자: 기름 +40과 재 5, 그리고 아직 없는 예시 유물 하나.
  /// 함정 방 보상 상자: 기름 +30 또는 재 5 중 하나(50:50, 기본값).
  void _openChest() {
    room.lootTaken = true;
    final at = player.pos - const Vec(0, 12);
    if (room.type == RoomType.treasure) {
      lantern.refill(Tuning.treasureOil);
      final ash = _gainAsh(Tuning.treasureAsh);
      texts.add(FloatingText('기름 +${Tuning.treasureOil.toInt()} · 재 +$ash', at, ttl: 1.5));
      final relic = Relic.roll(rng, relics);
      if (relic != null) {
        relics.add(relic);
        relic.apply(lantern, souls, boosts);
        lastRelic = relic;
        texts.add(FloatingText('유물: ${relic.koreanName}', at - const Vec(0, 22), ttl: 2));
      }
      if (relic != null) _pickupPose(PickupShow.relic); // 드는 포즈는 유물·무기만(12/19)
    } else if (rng.nextBool()) {
      lantern.refill(Tuning.trapChestOil);
      texts.add(FloatingText('기름 +${Tuning.trapChestOil.toInt()}', at, ttl: 1.5));
    } else {
      final ash = _gainAsh(Tuning.trapChestAsh);
      texts.add(FloatingText('재 +$ash', at, ttl: 1.5));
    }
  }

  /// 아이템을 머리 위로 드는 포즈(첫 테스트 후기 12/19). 싸움이 끝난 방에서만 보여 줘요.
  /// 유물을 얻거나 무기를 바꿀 때만 써요(둘째 후기 12/19: 영혼·기름·재는 포즈 없음).
  void _pickupPose(PickupShow what) {
    if (!doorsOpen) return;
    player.pickupShow = what;
    player.pickupTimer = Tuning.pickupPoseSeconds;
    player.sidestepTimer = 0;
    souls.grantInvulnerability(Tuning.pickupPoseSeconds); // 멈춰 있는 동안 가시에 맞지 않게
  }

  /// 재를 얻어요. 유물 '재를 모으는 주머니'가 있으면 20% 더 받아요.
  /// 얻은 개수를 돌려줘요.
  int _gainAsh(int amount) {
    final total = amount * boosts.ashScale + _ashFraction;
    final whole = (total + 1e-9).floor(); // 0.2를 5번 더하면 0.9999…가 될 수 있어서 아주 조금 더해요
    _ashFraction = total - whole;
    ashCarried += whole;
    return whole;
  }

  // ───────────────────────── 함정 방 ─────────────────────────

  /// 가시: 올라와 있을 때 밟으면 맞아요(옆걸음 중에는 무적이라 괜찮아요).
  /// 무너지는 바닥: 밟고 0.7초 뒤 구멍이 나요. 그때 위에 있으면 영혼 1칸을 잃고
  /// 마지막으로 안전했던 자리로 돌아가요. 구멍은 3초 뒤 다시 메워져요.
  void _updateTraps(double dt) {
    if (cracking.isEmpty && pits.isEmpty && room.type != RoomType.trap) return;
    for (final k in pits.keys.toList()) {
      pits[k] = pits[k]! - dt;
      if (pits[k]! <= 0) pits.remove(k);
    }
    final tx = (player.pos.x / tileSize).floor();
    final ty = (player.pos.y / tileSize).floor();
    final under = layout.tileAt(tx, ty);
    if (under == Tile.crumble && isPit(tx, ty) && !player.isSidestepping) {
      _fallIntoPit(); // 이미 뚫린 구멍으로 걸어 들어가도 떨어져요(구르기로는 건너뛸 수 있어요)
      return;
    }
    if (under == Tile.crumble && !isPit(tx, ty)) {
      cracking.putIfAbsent(_tileKey(tx, ty), () => Tuning.crumbleDelay);
    }
    for (final k in cracking.keys.toList()) {
      cracking[k] = cracking[k]! - dt;
      if (cracking[k]! > 0) continue;
      cracking.remove(k);
      pits[k] = Tuning.pitSeconds;
      if (k == _tileKey(tx, ty)) _fallIntoPit();
    }
    if (under == Tile.spike && spikeUp(tx)) {
      _hitPlayer(RoomLayout.centerOf(tx, ty) + Vec(player.facing.x * 4, player.facing.y * 4));
    }
    if (phase == RunPhase.playing && _isSafeSpot(player.pos)) _lastSafePos = player.pos;
  }

  /// 몸 전체(조금 여유 있게)가 보통 바닥 위에 있는 자리인지.
  /// 무너지는 바닥에 몸이 걸친 자리를 안전한 자리로 기억하면,
  /// 떨어진 뒤 그 자리로 돌아왔을 때 구멍에 끼어서 못 움직였어요(첫 테스트 후기 12/19).
  bool _isSafeSpot(Vec p) {
    const r = Player.radius + 1;
    final x0 = ((p.x - r) / tileSize).floor();
    final x1 = ((p.x + r) / tileSize).floor();
    final y0 = ((p.y - r) / tileSize).floor();
    final y1 = ((p.y + r) / tileSize).floor();
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (layout.tileAt(x, y) != Tile.floor) return false;
      }
    }
    return true;
  }

  /// 떨어진 뒤 돌아갈 자리. 기억한 자리가 안전하지 않으면 가장 가까운 안전한 바닥 칸 한가운데로 가요.
  Vec _respawnSpot(Vec from) {
    if (_isSafeSpot(_lastSafePos)) return _lastSafePos;
    Vec? best;
    var bestD = double.infinity;
    for (var y = 1; y < layout.height - 1; y++) {
      for (var x = 1; x < layout.width - 1; x++) {
        final c = RoomLayout.centerOf(x, y);
        if (!_isSafeSpot(c)) continue;
        final d = c.distanceTo(from);
        if (d < bestD) {
          bestD = d;
          best = c;
        }
      }
    }
    return best ?? _lastSafePos;
  }

  void _fallIntoPit() {
    souls.loseOne();
    souls.grantInvulnerability(Tuning.invulnerableSeconds);
    player.pos = _respawnSpot(player.pos);
    _lastSafePos = player.pos;
    player.knock = Vec.zero;
    player.sidestepTimer = 0;
    sounds.add(Sfx.playerHurt);
    texts.add(FloatingText('떨어졌어요!', player.pos - const Vec(0, 12)));
    if (souls.isDead) _die();
  }

  // ───────────────────────── 올빼미 상점 ─────────────────────────

  /// 올빼미 상점이 파는 유물 하나(상점방에 처음 들어갈 때 아직 없는 유물 중에서 골라요).
  Relic? shopRelic;
  bool shopRelicSold = false;

  bool get canBuyShopRelic {
    final r = shopRelic;
    return r != null && !shopRelicSold && !relics.contains(r) && ashCarried >= Tuning.shopRelicPrice;
  }

  /// 상점 유물을 사요(사용자 요청 12/19). 살 수 없으면 false.
  bool buyShopRelic() {
    if (phase != RunPhase.shopMenu || !canBuyShopRelic) return false;
    final r = shopRelic!;
    ashCarried -= Tuning.shopRelicPrice;
    relics.add(r);
    r.apply(lantern, souls, boosts);
    lastRelic = r;
    shopRelicSold = true;
    sounds.add(Sfx.pickup);
    return true;
  }

  bool canBuy(ShopItem item) {
    if (ashCarried < item.price) return false;
    return switch (item) {
      ShopItem.oil => !lantern.isFull,
      ShopItem.soulShard => souls.current < souls.max,
    };
  }

  /// 재를 내고 물건을 사요. 살 수 없으면 false.
  bool buy(ShopItem item) {
    if (phase != RunPhase.shopMenu || !canBuy(item)) return false;
    ashCarried -= item.price;
    switch (item) {
      case ShopItem.oil:
        lantern.refill(Tuning.shopOilAmount.toDouble());
      case ShopItem.soulShard:
        souls.heal(1);
    }
    sounds.add(item == ShopItem.oil ? Sfx.oilPickup : Sfx.pickup);
    return true;
  }

  /// 수집가 올빼미에게 가진 유물을 그 유물의 판매 값(데모는 재 5개)에 팔아요.
  /// 팔면 그 유물 효과는 바로 사라져요. 상점 창이 아니거나 없는 유물이면 false.
  bool sellRelic(Relic relic) {
    if (phase != RunPhase.shopMenu || !relics.remove(relic)) return false;
    relic.remove(lantern, souls, boosts);
    ashCarried += relic.sellPrice; // 파는 값에는 재 주머니 배율을 안 붙여요
    sounds.add(Sfx.pickup);
    return true;
  }

  /// 상점 카운터의 장식 피규어를 눌러요. 팔지 않는 물건이라 올빼미가 대사만 해요.
  /// 처음 누르면 "이건 비매품이야.", 그 뒤로는 무작위 대사예요. 상점 창이 아니면 null.
  String? tapFigurine(OwlFigurine figurine) {
    if (phase != RunPhase.shopMenu) return null;
    final firstTime = _figurinesSeen.add(figurine);
    return owlLine = figurine.pickLine(_chatRng, firstTime: firstTime, last: owlLine);
  }

  void closeShop() {
    if (phase == RunPhase.shopMenu) phase = RunPhase.playing;
  }

  /// 짧은 옆걸음: 1칸을 빠르게 옮기며 그동안 무적이에요.
  /// 조이스틱을 밀고 있으면 그 방향, 아니면 바라보는 방향의 옆으로 비켜요.
  bool sidestep(Vec move) {
    final p = player;
    if (p.sidestepCooldown > 0 || p.isSidestepping) return false;
    p.sidestepDir = move.length > 0.2 ? move.normalized : p.facing.perpendicular;
    p.sidestepTimer = Tuning.sidestepSeconds;
    p.sidestepCooldown = Tuning.sidestepCooldown;
    souls.grantInvulnerability(Tuning.sidestepSeconds + 0.05);
    sounds.add(Sfx.dodge);
    return true;
  }

  void _updateSoulHold(double dt, GameInput input) {
    if (!input.soulHeld) {
      soulHoldProgress = 0;
      _soulNeedsRelease = false;
      return;
    }
    if (_soulNeedsRelease || !souls.canFeedLantern()) {
      soulHoldProgress = 0;
      return;
    }
    soulHoldProgress += dt / Tuning.soulHoldSeconds;
    if (soulHoldProgress >= 1) {
      souls.feedLantern();
      lantern.refill(Tuning.soulToOil);
      sounds.add(Sfx.ignite);
      texts.add(FloatingText('+${Tuning.soulToOil.toInt()}', player.pos - const Vec(0, 12)));
      soulHoldProgress = 0;
      _soulNeedsRelease = true;
    }
  }

  // ───────────────────────── 공격 ─────────────────────────

  Enemy? _nearestVisibleEnemy() {
    Enemy? best;
    var bestD = Tuning.autoAimTiles * tileSize;
    for (final e in enemies) {
      final d = e.pos.distanceTo(player.pos);
      if (d < bestD && isVisible(e.pos, margin: e.radius)) {
        best = e;
        bestD = d;
      }
    }
    return best;
  }

  void _aim() {
    final target = _nearestVisibleEnemy();
    if (target != null) {
      player.facing = (target.pos - player.pos).normalized;
    }
  }

  void _updateAttack(double dt, GameInput input) {
    final p = player;
    p.attackCooldown -= dt;
    if (p.swingTimer > 0) p.swingTimer -= dt;
    if (!input.attackHeld || p.attackCooldown > 0) return;
    p.attackCooldown = attackInterval;
    _aim();
    final w = p.weapon;
    if (w.arcDegrees <= 0) {
      // 활·스태프: 멀리 쏘는 공격. 스태프(랜턴 지팡이)는 한 발에 기름 1이 들어요(기획서).
      if (w == Weapon.staff && !lantern.spendForFlame()) return;
      p.swingTimer = 0.15;
      sounds.add(w == Weapon.staff ? Sfx.lanternThrow : Sfx.swing);
      _shoot(w.reachTiles, attackDamage,
          arrow: w == Weapon.bow, splash: w == Weapon.staff ? stats.attack * Tuning.staffSplashScale : 0);
      return;
    }
    p.swingTimer = 0.15;
    sounds.add(w.isTwoHanded ? Sfx.swingHeavy : Sfx.swing);
    p.swingAngle = p.facing.angle;
    final reach = w.reachTiles * tileSize;
    final halfArc = w.arcDegrees / 2 * pi / 180;
    for (final e in enemies) {
      final to = e.pos - p.pos;
      if (to.length > reach + e.radius) continue;
      if (w.arcDegrees < 360 && to.length > e.radius && angleBetween(to.angle, p.swingAngle) > halfArc) {
        continue;
      }
      _damageEnemy(e, attackDamage, w.knockback);
    }
  }

  /// 불꽃 던지기를 다시 쓰기까지 남은 시간(초). 난사를 막아요(12/19).
  double flameCooldown = 0;

  /// 0이면 바로 쓸 수 있고, 1이면 막 던진 참이에요(랜턴 버튼을 흐리게 그릴 때 써요).
  double get flameCooldownFraction => (flameCooldown / Tuning.flameCooldownSeconds).clamp(0.0, 1.0);

  void _updateFlame(double dt, GameInput input) {
    if (flameCooldown > 0) flameCooldown -= dt;
    if (!input.takeFlame()) return;
    if (!flameAvailable) return; // 양손 무기: 버튼이 회색으로 꺼져 있어요
    if (flameCooldown > 0) return; // 아직 다시 던질 수 없어요
    if (!lantern.spendForFlame()) return;
    _aim();
    _shoot(Tuning.flameRangeTiles, Tuning.flameDamage);
    sounds.add(Sfx.lanternThrow);
    flameCooldown = Tuning.flameCooldownSeconds;
  }

  void _shoot(double rangeTiles, double damage, {bool arrow = false, double splash = 0}) {
    final v = player.facing * (Tuning.flameSpeedTilesPerSecond * tileSize);
    projectiles.add(Projectile(player.pos, v, rangeTiles * tileSize, damage, arrow: arrow, splash: splash));
  }

  void _damageEnemy(Enemy e, double base, double knockback) {
    final hit = Luck.rollDamage(base, stats.luck, rng);
    e.hurt(hit.damage, player.pos, knockback);
    sounds.add(Sfx.hit);
    if (hit.crit) texts.add(FloatingText('치명타!', e.pos - const Vec(0, 10)));
  }

  void _updateProjectiles(double dt) {
    for (final pr in List.of(projectiles)) {
      final step = pr.velocity * dt;
      pr.pos = pr.pos + step;
      pr.travelLeft -= step.length;
      var gone = pr.travelLeft <= 0 || _collides(pr.pos, 2, playerMove: false);
      if (!gone) {
        for (final e in enemies) {
          if (!e.isDead && e.pos.distanceTo(pr.pos) < e.radius + 3) {
            _damageEnemy(e, pr.damage, 3);
            if (pr.splash > 0) {
              // 스태프: 맞은 적 둘레 1칸 안의 다른 적도 불에 데요.
              for (final o in enemies) {
                if (o == e || o.isDead) continue;
                if (o.pos.distanceTo(e.pos) <= Tuning.staffSplashTiles * tileSize + o.radius) {
                  _damageEnemy(o, pr.splash, 2);
                }
              }
              effects.add(Effect(EffectKind.hit, e.pos));
            }
            gone = true;
            break;
          }
        }
      }
      if (gone) {
        projectiles.remove(pr);
        effects.add(Effect(EffectKind.hit, pr.pos));
        sounds.add(Sfx.fireHit);
      }
    }
  }

  void _removeDead() {
    for (final e in List.of(enemies)) {
      if (!e.isDead) continue;
      enemies.remove(e);
      kills++;
      _lastKillPos = e.pos;
      effects.add(Effect(EffectKind.smoke, e.pos));
      sounds.add(Sfx.enemyDie);
      if (e.kind.isBoss) {
        _onBossDefeated(e);
      } else {
        drops.add(Drop(DropKind.ash, e.pos, Tuning.ashPerEnemy));
        if (rng.nextDouble() < Tuning.oilDropChance) {
          drops.add(Drop(DropKind.oil, e.pos + const Vec(4, 3), Tuning.oilDropAmount.toInt()));
        }
      }
    }
  }

  void _onBossDefeated(Enemy king) {
    enemies.clear(); // 불려 나온 쥐도 함께 사라져요
    drops.add(Drop(DropKind.soulShard, king.pos, 1));
    drops.add(Drop(DropKind.ash, king.pos + const Vec(6, 0), Tuning.ashPerFloorBoss));
    altar = Altar.roll(rng, traits);
    altarPos = layout.center;
    texts.add(FloatingText('등불 제단이 나타났어요', layout.center - const Vec(0, 20), ttl: 2));
  }

  // ───────────────────────── 맞기 ─────────────────────────

  /// 곰: 이번 층에서 아직 첫 공격을 막지 않았는지
  bool guardReady = false;

  void _hitPlayer(Vec from) {
    if (souls.isInvulnerable) return;
    if (guardReady) {
      guardReady = false;
      texts.add(FloatingText('막았다!', player.pos - const Vec(0, 12)));
      souls.grantInvulnerability(0.5);
      sounds.add(Sfx.fireHit);
      return;
    }
    if (Luck.rollDodge(stats.luck, rng)) {
      texts.add(FloatingText('회피!', player.pos - const Vec(0, 12)));
      souls.grantInvulnerability(0.5);
      return;
    }
    if (souls.takeHit()) {
      sounds.add(Sfx.playerHurt);
      player.knock = (player.pos - from).normalized * (Tuning.hitKnockbackPixels * 8);
      if (souls.isDead) _die();
    }
  }

  void _fearDamage() {
    souls.loseOne();
    sounds.add(Sfx.fearTick);
    texts.add(FloatingText('공포!', player.pos - const Vec(0, 12)));
    if (souls.isDead) _die();
  }

  void _die() {
    ashLostOnDeath = ashCarried;
    ashCarried = 0; // 들고 있던 재는 사라져요
    phase = RunPhase.dead;
  }

  // ───────────────────────── 바닥 물건·방 깨기 ─────────────────────────

  bool _onPuddle(Vec p) => puddles.any((w) => w.pos.distanceTo(p) < w.radius + 2);

  void _updatePuddles(double dt) {
    for (final w in puddles) {
      w.ttl -= dt;
    }
    puddles.removeWhere((w) => w.ttl <= 0);
  }

  void _updateDrops(double dt) {
    final roomDone = enemies.isEmpty;
    for (final d in List.of(drops)) {
      final to = player.pos - d.pos;
      // 방을 다 깨면 남은 물건이 플레이어에게 날아와요.
      if (roomDone || to.length < 2 * tileSize) {
        d.pos = d.pos + to.normalized * (min(to.length, 140 * dt));
      }
      if (to.length < 8) {
        drops.remove(d);
        _pickUp(d);
      }
    }
  }

  void _pickUp(Drop d) {
    switch (d.kind) {
      case DropKind.oil:
        lantern.refill(d.amount.toDouble());
        sounds.add(Sfx.oilPickup);
        texts.add(FloatingText('기름 +${d.amount}', player.pos - const Vec(0, 12)));
      case DropKind.ash:
        _gainAsh(d.amount);
        sounds.add(Sfx.pickup);
      case DropKind.soulShard:
        souls.heal(d.amount);
        sounds.add(Sfx.pickup);
        texts.add(FloatingText('영혼 +${d.amount}', player.pos - const Vec(0, 12)));
    }
  }

  void _checkRoomClear() {
    if (room.cleared || enemies.isNotEmpty) return;
    room.cleared = true;
    doorsOpen = true;
    sounds.add(Sfx.doorsOpen);
    // 방 정리 보상(사용자 결정 12/19): 적이 있던 방을 다 깨면 25%로 영혼 1칸이 떨어져요.
    // 보스방은 보스가 이미 영혼을 떨어뜨려서 빼요.
    if (room.type != RoomType.boss && rng.nextDouble() < Tuning.roomClearSoulChance) {
      drops.add(Drop(DropKind.soulShard, _lastKillPos ?? layout.center, 1));
      texts.add(FloatingText('영혼이 떨어졌어요', (_lastKillPos ?? layout.center) - const Vec(0, 12)));
    }
  }

  void _tickTexts(double dt) {
    for (final t in texts) {
      t.ttl -= dt;
      t.pos = t.pos - Vec(0, 12 * dt);
    }
    texts.removeWhere((t) => t.ttl <= 0);
    for (final f in effects) {
      f.age += dt;
    }
    effects.removeWhere((f) => f.age >= f.life);
  }

  // ───────────────────────── 제단 메뉴 ─────────────────────────

  bool takeAltarReward(AltarReward reward) {
    final a = altar;
    if (a == null || !a.canTakeReward) return false;
    switch (reward) {
      case AltarReward.fullOil:
        lantern.fill();
      case AltarReward.soul:
        souls.heal(1);
    }
    a.rewardTaken = reward;
    sounds.add(Sfx.ignite);
    return true;
  }

  bool chooseTrait(Trait t) {
    final a = altar;
    if (a == null || !a.canChooseTrait || !a.offeredTraits.contains(t)) return false;
    a.traitChosen = t;
    traits.add(t);
    sounds.add(Sfx.altarChime);
    return true;
  }

  /// 들고 있는 재를 모두 바쳐요. 바친 재는 영구히 남아요.
  int offerAsh() {
    final a = altar;
    if (a == null || ashCarried <= 0) return 0;
    final n = ashCarried;
    a.ashOffered += n;
    ashCarried = 0;
    onAshOffered?.call(n);
    sounds.add(Sfx.ignite);
    return n;
  }

  void closeAltarMenu() {
    if (phase == RunPhase.altarMenu) phase = RunPhase.playing;
  }

  /// 층마다 나오는 적. 1층은 쥐와 촛농 덩어리, 2층부터는 둘 중 하나씩을
  /// 해골 파수꾼(쥐 자리)과 그림자 나방(촛농 덩어리 자리)으로 바꿔요(12/24).
  EnemyKind _spawnKind(SpawnKind s, int index) {
    if (floor < 2) return s == SpawnKind.rat ? EnemyKind.sootRat : EnemyKind.waxBlob;
    final swap = index.isEven;
    return switch (s) {
      SpawnKind.rat => swap ? EnemyKind.skeletonGuard : EnemyKind.sootRat,
      SpawnKind.blob => swap ? EnemyKind.shadowMoth : EnemyKind.waxBlob,
    };
  }

  void _updateBones(double dt) {
    for (final b in List.of(bones)) {
      final step = b.velocity * dt;
      b.pos = b.pos + step;
      b.age += dt;
      b.travelLeft -= step.length;
      var gone = b.travelLeft <= 0 || _collides(b.pos, 2, playerMove: false);
      if (!gone && b.pos.distanceTo(player.pos) < Player.radius + 3) {
        _hitPlayer(b.pos);
        gone = true;
      }
      if (gone) {
        bones.remove(b);
        if (b.glob) {
          effects.add(Effect(EffectKind.globSplat, b.pos));
          if (!_collides(b.pos, 3, playerMove: false)) puddles.add(Puddle(b.pos, 4));
        } else {
          effects.add(Effect(EffectKind.boneBreak, b.pos));
        }
      }
    }
  }

  // ───────────────────────── EnemyWorld (적이 쓰는 기능) ─────────────────────────

  @override
  Vec get playerPos => player.pos;

  @override
  bool moveEnemy(Enemy e, Vec delta) {
    final r = _moveCircle(e.pos, e.radius, delta);
    e.pos = r.pos;
    return r.blocked;
  }

  @override
  void dropWax(Vec pos) => puddles.add(Puddle(pos, 4));

  @override
  void summonRat(Vec pos) {
    final spot = _collides(pos, EnemyKind.sootRat.radius, playerMove: false) ? layout.center : pos;
    enemies.add(Enemy(EnemyKind.sootRat, spot)..dashCooldown = 1.5);
  }

  @override
  int get smallRatCount => enemies.where((e) => !e.kind.isBoss).length;

  @override
  void throwBone(Vec from, Vec dir) {
    bones.add(Bone(from, dir * (EnemyKind.boneTilesPerSecond * tileSize), 8 * tileSize));
    sounds.add(Sfx.swing);
  }

  @override
  bool drainOil(double amount) {
    if (lantern.oil <= 0) return false;
    lantern.oil = (lantern.oil - amount).clamp(0, lantern.maxOil).toDouble();
    return true;
  }

  @override
  bool get mothsKeepAway => traits.contains(Trait.mothPowder);

  @override
  void waxSlam(Vec center) {
    puddles.add(Puddle(center + const Vec(0, 6), 6, big: true));
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3 + rng.nextDouble() * 0.4;
      final p = center + Vec(cos(a), sin(a)) * (2.2 * tileSize);
      if (!_collides(p, 4, playerMove: false)) puddles.add(Puddle(p, 5, big: true));
    }
    effects.add(Effect(EffectKind.smoke, center));
    sounds.add(Sfx.swingHeavy);
    if (center.distanceTo(player.pos) < EnemyKind.giantSlamTiles * tileSize + Player.radius) _hitPlayer(center);
  }

  @override
  void throwGlob(Vec from, Vec dir) {
    bones.add(Bone(from, dir * (3.5 * tileSize), 5 * tileSize, glob: true));
  }

  @override
  void waxSplash(Vec at) {
    for (var i = 0; i < 3; i++) {
      final p = at + Vec(rng.nextDouble() * 24 - 12, rng.nextDouble() * 24 - 12);
      if (!_collides(p, 3, playerMove: false)) puddles.add(Puddle(p, 4));
    }
    effects.add(Effect(EffectKind.smoke, at));
    sounds.add(Sfx.swingHeavy);
  }
}
