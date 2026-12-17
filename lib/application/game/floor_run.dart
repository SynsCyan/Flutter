// application 계층: 1층 한 판 진행
//
// domain의 규칙(등불, 영혼, 지도, 방 모양, 적, 제단)을 엮어서
// "매 프레임 무슨 일이 일어나는지"를 정해요. Flame을 모르는 순수 Dart라서
// 화면 없이도 테스트할 수 있어요. 화면은 이 상태를 읽어서 그리기만 해요.
//
// 테스트 버전 흐름: 무기방 → 묘지 방들 → 보스방(그을음 쥐 왕) → 제단 → 계단
import 'dart:math';

import '../../domain/game/altar.dart';
import '../../domain/game/character.dart';
import '../../domain/game/enemy.dart';
import '../../domain/game/floor_map.dart';
import '../../domain/game/geometry.dart';
import '../../domain/game/lantern.dart';
import '../../domain/game/luck.dart';
import '../../domain/game/room_layout.dart';
import '../../domain/game/souls.dart';
import '../../domain/game/tuning.dart';
import '../../domain/game/weapon.dart';
import 'game_input.dart';

enum RunPhase { playing, altarMenu, dead, cleared }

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

  Player(this.pos, this.weapon);

  bool get isSidestepping => sidestepTimer > 0;
}

class Projectile {
  Vec pos;
  final Vec velocity;
  double travelLeft;
  final double damage;

  Projectile(this.pos, this.velocity, this.travelLeft, this.damage);
}

class Puddle {
  static const double radius = 6;
  final Vec pos;
  double ttl;
  Puddle(this.pos, this.ttl);
}

enum DropKind { oil, ash, soulShard }

class Drop {
  final DropKind kind;
  Vec pos;
  final int amount;
  Drop(this.kind, this.pos, this.amount);
}

class FloatingText {
  final String text;
  Vec pos;
  double ttl;
  FloatingText(this.text, this.pos, {this.ttl = 0.8});
}

class FloorRun implements EnemyWorld {
  final Character character;
  final FloorMap map;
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
  final List<Drop> drops = [];
  final List<FloatingText> texts = [];
  final Set<Trait> traits = {};

  Weapon? pedestalWeapon;
  Altar? altar;
  Vec? altarPos;
  int ashCarried = 0;
  int ashLostOnDeath = 0;
  RunPhase phase = RunPhase.playing;
  bool doorsOpen = true;
  double soulHoldProgress = 0; // 0~1
  bool _soulNeedsRelease = false;
  double elapsed = 0;

  FloorRun._(this.character, this.map, this.rng, this.onAshOffered)
      : souls = Souls(character.stats.souls);

  factory FloorRun.start({
    required int seed,
    Character character = Character.retriever,
    void Function(int amount)? onAshOffered,
  }) {
    final map = FloorGenerator.generate(seed: seed);
    final run = FloorRun._(character, map, Random(seed), onAshOffered);
    run.pedestalWeapon = character.weaponRoomOffer;
    run.player = Player(Vec.zero, character.startWeapon);
    run._enterRoom(map.start, null);
    return run;
  }

  // ───────────────────────── 읽기 전용 도우미 ─────────────────────────

  CharacterStats get stats => character.stats;

  double get attackInterval =>
      stats.attackInterval * player.weapon.intervalMultiplier;
  double get attackDamage => stats.attack * player.weapon.damageMultiplier;

  bool get flameAvailable => player.weapon.allowsFlameThrow;

  double get visionRadiusPx => lantern.visionTiles * tileSize;

  Vec? get pedestalPos => room.type == RoomType.weapon
      ? RoomLayout.centerOf(layout.width ~/ 2, layout.height ~/ 2 - 1)
      : null;

  Vec? get stairsPos => (room.type == RoomType.boss && (altar?.stairsOpen ?? false))
      ? RoomLayout.centerOf(layout.width ~/ 2, 2)
      : null;

  /// 이 위치가 지금 보이는지(어두운 방에서는 등불 빛 안만 보여요).
  bool isVisible(Vec p, {double margin = 0}) {
    if (!room.type.isDark) return true;
    if (p.distanceTo(player.pos) <= visionRadiusPx + margin) return true;
    final a = altarPos;
    return a != null && p.distanceTo(a) <= 1.5 * tileSize + margin;
  }

  bool _near(Vec? p) =>
      p != null && p.distanceTo(player.pos) <= Tuning.interactTiles * tileSize;

  SpecialAction get specialAction {
    if (pedestalWeapon != null && _near(pedestalPos)) return SpecialAction.select;
    if (altar != null && _near(altarPos)) return SpecialAction.select;
    return SpecialAction.dodge;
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
    if (lantern.tick(dt)) _fearDamage();
    if (phase != RunPhase.playing) return;

    _updateSoulHold(dt, input);
    _updateSpecial(input);
    if (phase != RunPhase.playing) return;
    _movePlayer(dt, input);
    if (phase != RunPhase.playing) return;
    _updateAttack(dt, input);
    _updateFlame(input);

    for (final e in List.of(enemies)) {
      e.update(dt, this);
      if (e.pos.distanceTo(player.pos) < e.radius + Player.radius - 1) {
        _hitPlayer(e.pos);
      }
    }
    _updateProjectiles(dt);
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
    if (p.isSidestepping) {
      p.sidestepTimer -= dt;
      final speed = Tuning.sidestepTiles * tileSize / Tuning.sidestepSeconds;
      delta = p.sidestepDir * (speed * dt);
    } else {
      var m = input.move;
      if (m.length > 1) m = m.normalized;
      var speed = stats.moveTilesPerSecond * tileSize;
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
        final t = entry.value;
        final center = RoomLayout.centerOf(t.x, t.y);
        if ((p.pos.x - center.x).abs() < tileSize / 2 &&
            (p.pos.y - center.y).abs() < tileSize / 2) {
          final next = map.neighbor(room, entry.key);
          if (next != null) {
            _enterRoom(next, entry.key.opposite);
            return;
          }
        }
      }
    }
    final s = stairsPos;
    if (s != null && s.distanceTo(p.pos) < tileSize * 0.7) {
      phase = RunPhase.cleared;
    }
  }

  void _enterRoom(RoomNode next, Dir? fromDoor) {
    room = next;
    room.visited = true;
    final variant = (map.seed * 31 + room.cell.x * 7 + room.cell.y * 13) % 8;
    layout = RoomLayout.build(room, variant: variant);
    enemies.clear();
    projectiles.clear();
    puddles.clear();
    drops.clear();
    player.pos = fromDoor == null
        ? RoomLayout.centerOf(layout.width ~/ 2, layout.height ~/ 2 + 1)
        : layout.entryPoint(fromDoor);
    player.knock = Vec.zero;
    player.sidestepTimer = 0;

    if (!room.cleared) {
      switch (room.type) {
        case RoomType.graveyard:
          for (final s in layout.spawns) {
            final kind =
                s.kind == SpawnKind.rat ? EnemyKind.sootRat : EnemyKind.waxBlob;
            enemies.add(Enemy(kind, RoomLayout.centerOf(s.x, s.y)));
          }
        case RoomType.boss:
          enemies.add(Enemy(EnemyKind.sootRatKing,
              RoomLayout.centerOf(layout.width ~/ 2, 4)));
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
        return false;
      case Tile.door:
        return !(playerMove && doorsOpen);
      case Tile.wall:
      case Tile.grave:
      case Tile.pedestal:
        return true;
    }
  }

  bool _collides(Vec p, double r, {required bool playerMove}) {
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
  ({Vec pos, bool blocked}) _moveCircle(Vec pos, double r, Vec delta,
      {bool playerMove = false}) {
    final steps = max(1, (delta.length / 4).ceil());
    final step = delta * (1 / steps);
    var p = pos;
    var blocked = false;
    for (var i = 0; i < steps; i++) {
      final nx = Vec(p.x + step.x, p.y);
      if (!_collides(nx, r, playerMove: playerMove)) {
        p = nx;
      } else if (step.x != 0) {
        blocked = true;
      }
      final ny = Vec(p.x, p.y + step.y);
      if (!_collides(ny, r, playerMove: playerMove)) {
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
    switch (specialAction) {
      case SpecialAction.select:
        if (pedestalWeapon != null && _near(pedestalPos)) {
          // 받침대 무기와 들고 있던 무기를 바꿔요. 다시 누르면 되돌릴 수 있어요.
          final old = player.weapon;
          player.weapon = pedestalWeapon!;
          pedestalWeapon = old;
          texts.add(FloatingText(player.weapon.koreanName, player.pos - const Vec(0, 12)));
        } else if (altar != null) {
          phase = RunPhase.altarMenu;
        }
      case SpecialAction.dodge:
        sidestep(input.move);
      case SpecialAction.talk:
        break;
    }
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
      // 활·스태프: 멀리 쏘는 공격 (테스트 버전에는 아직 안 나와요)
      _shoot(w.reachTiles, attackDamage);
      return;
    }
    p.swingTimer = 0.15;
    p.swingAngle = p.facing.angle;
    final reach = w.reachTiles * tileSize;
    final halfArc = w.arcDegrees / 2 * pi / 180;
    for (final e in enemies) {
      final to = e.pos - p.pos;
      if (to.length > reach + e.radius) continue;
      if (w.arcDegrees < 360 && to.length > e.radius &&
          angleBetween(to.angle, p.swingAngle) > halfArc) {
        continue;
      }
      _damageEnemy(e, attackDamage, w.knockback);
    }
  }

  void _updateFlame(GameInput input) {
    if (!input.takeFlame()) return;
    if (!flameAvailable) return; // 양손 무기: 버튼이 회색으로 꺼져 있어요
    if (!lantern.spendForFlame()) return;
    _aim();
    _shoot(Tuning.flameRangeTiles, Tuning.flameDamage);
  }

  void _shoot(double rangeTiles, double damage) {
    final v = player.facing * (Tuning.flameSpeedTilesPerSecond * tileSize);
    projectiles.add(Projectile(player.pos, v, rangeTiles * tileSize, damage));
  }

  void _damageEnemy(Enemy e, double base, double knockback) {
    final hit = Luck.rollDamage(base, stats.luck, rng);
    e.hurt(hit.damage, player.pos, knockback);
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
            gone = true;
            break;
          }
        }
      }
      if (gone) projectiles.remove(pr);
    }
  }

  void _removeDead() {
    for (final e in List.of(enemies)) {
      if (!e.isDead) continue;
      enemies.remove(e);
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

  void _hitPlayer(Vec from) {
    if (souls.isInvulnerable) return;
    if (Luck.rollDodge(stats.luck, rng)) {
      texts.add(FloatingText('회피!', player.pos - const Vec(0, 12)));
      souls.grantInvulnerability(0.5);
      return;
    }
    if (souls.takeHit()) {
      player.knock = (player.pos - from).normalized * (Tuning.hitKnockbackPixels * 8);
      if (souls.isDead) _die();
    }
  }

  void _fearDamage() {
    souls.loseOne();
    texts.add(FloatingText('공포!', player.pos - const Vec(0, 12)));
    if (souls.isDead) _die();
  }

  void _die() {
    ashLostOnDeath = ashCarried;
    ashCarried = 0; // 들고 있던 재는 사라져요
    phase = RunPhase.dead;
  }

  // ───────────────────────── 바닥 물건·방 깨기 ─────────────────────────

  bool _onPuddle(Vec p) =>
      puddles.any((w) => w.pos.distanceTo(p) < Puddle.radius + 2);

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
        texts.add(FloatingText('기름 +${d.amount}', player.pos - const Vec(0, 12)));
      case DropKind.ash:
        ashCarried += d.amount;
      case DropKind.soulShard:
        souls.heal(d.amount);
        texts.add(FloatingText('영혼 +${d.amount}', player.pos - const Vec(0, 12)));
    }
  }

  void _checkRoomClear() {
    if (room.cleared || enemies.isNotEmpty) return;
    room.cleared = true;
    doorsOpen = true;
  }

  void _tickTexts(double dt) {
    for (final t in texts) {
      t.ttl -= dt;
      t.pos = t.pos - Vec(0, 12 * dt);
    }
    texts.removeWhere((t) => t.ttl <= 0);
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
    return true;
  }

  bool chooseTrait(Trait t) {
    final a = altar;
    if (a == null || !a.canChooseTrait || !a.offeredTraits.contains(t)) return false;
    a.traitChosen = t;
    traits.add(t);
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
    return n;
  }

  void closeAltarMenu() {
    if (phase == RunPhase.altarMenu) phase = RunPhase.playing;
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
    final spot = _collides(pos, EnemyKind.sootRat.radius, playerMove: false)
        ? layout.center
        : pos;
    enemies.add(Enemy(EnemyKind.sootRat, spot)..dashCooldown = 1.5);
  }

  @override
  int get smallRatCount => enemies.where((e) => !e.kind.isBoss).length;
}
