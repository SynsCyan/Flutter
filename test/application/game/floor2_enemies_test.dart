import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/altar.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/domain/game/weapon.dart';
import 'package:hello_world/domain/game/enemy.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/room_decor.dart';
import 'package:hello_world/domain/game/tuning.dart';

import 'floor2_test.dart' show clearBossAndTakeStairs;
import 'special_rooms_test.dart' as rooms;

/// 2층 빈 시작 방에서 시작하는 판. 적을 시험할 땐 방에 있던 적을 치우고 하나만 둬요.
FloorRun floor2() {
  final run = FloorRun.start(seed: 11, lastFloor: 2);
  clearBossAndTakeStairs(run);
  expect(run.floor, 2);
  return run;
}

void step(FloorRun run, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    run.update(1 / 60, GameInput());
  }
}

void main() {
  test('1층 데모는 그대로: 전투방에는 쥐·촛농 덩어리, 보스는 그을음 쥐 왕', () {
    for (final seed in [3, 7, 11]) {
      final run = FloorRun.start(seed: seed);
      rooms.goToRoom(run, RoomType.graveyard);
      expect(run.enemies.map((e) => e.kind).toSet().difference({EnemyKind.sootRat, EnemyKind.waxBlob}), isEmpty);
      final boss = FloorRun.start(seed: seed);
      rooms.goToRoom(boss, RoomType.boss);
      expect(boss.boss!.kind, EnemyKind.sootRatKing);
      expect(boss.decor.any((d) => d.sprite == RoomDecor.batSprite), isFalse);
    }
  });

  test('2층: 전투방에 해골 파수꾼·그림자 나방이 섞여 나오고, 보스는 촛농 거인(체력 35)', () {
    final run = floor2();
    final kinds = <EnemyKind>{};
    for (final r in run.map.rooms.values.where((r) => r.type == RoomType.graveyard || r.type == RoomType.fog)) {
      final t = FloorRun.start(seed: 11, lastFloor: 2);
      clearBossAndTakeStairs(t);
      rooms.goToRoom(t, r.type);
      kinds.addAll(t.enemies.map((e) => e.kind));
    }
    expect(kinds.contains(EnemyKind.skeletonGuard) || kinds.contains(EnemyKind.shadowMoth), isTrue);
    rooms.goToRoom(run, RoomType.boss);
    expect(run.boss!.kind, EnemyKind.waxGiant);
    expect(run.boss!.hp, 35);
  });

  test('해골 파수꾼: 거리를 두고 신호(뼈 들기) 뒤에 뼈를 던지고, 뼈에 맞으면 영혼이 줄어요', () {
    final run = floor2();
    run.enemies.clear();
    final skel = Enemy(EnemyKind.skeletonGuard, run.player.pos + const Vec(4 * tileSize, 0));
    run.enemies.add(skel);
    final before = run.souls.current;
    var sawWindup = false, sawBone = false;
    for (var i = 0; i < 60 * 5 && run.souls.current == before; i++) {
      run.update(1 / 60, GameInput());
      sawWindup |= skel.state == EnemyState.windup;
      sawBone |= run.bones.isNotEmpty;
    }
    expect(sawWindup, isTrue);
    expect(sawBone, isTrue);
    expect(run.souls.current, before - 1);
  });

  test('해골 파수꾼: 너무 가까우면 뒤로 물러나요', () {
    final run = floor2();
    run.enemies.clear();
    final skel = Enemy(EnemyKind.skeletonGuard, run.player.pos + const Vec(1.5 * tileSize, 0));
    run.enemies.add(skel);
    final d0 = skel.pos.distanceTo(run.player.pos);
    step(run, 0.4);
    expect(skel.pos.distanceTo(run.player.pos), greaterThan(d0));
  });

  test('그림자 나방: 곁에 붙어 기름을 빨아가고, 몸에 닿아도 영혼은 안 줄어요', () {
    final run = floor2();
    run.enemies.clear();
    final moth = Enemy(EnemyKind.shadowMoth, run.player.pos + const Vec(3 * tileSize, 0));
    run.enemies.add(moth);
    final oil0 = run.lantern.oil, souls0 = run.souls.current;
    step(run, 3);
    expect(moth.state, EnemyState.drain);
    expect(run.lantern.oil, lessThan(oil0 - 5));
    expect(run.souls.current, souls0);
  });

  test('특성 나방 분가루가 있으면 나방이 3.5칸 안으로 오지 않아요', () {
    final run = floor2();
    run.traits.add(Trait.mothPowder);
    run.enemies.clear();
    final moth = Enemy(EnemyKind.shadowMoth, run.player.pos + const Vec(2 * tileSize, 0));
    run.enemies.add(moth);
    final oil0 = run.lantern.oil;
    step(run, 2);
    expect(moth.pos.distanceTo(run.player.pos), greaterThan(2.5 * tileSize));
    expect(moth.state, isNot(EnemyState.drain));
    expect(run.lantern.oil, greaterThan(oil0 - 2));
  });

  test('촛농 거인: 두 팔을 드는 신호 뒤에 내려쳐서 큰 촛농 웅덩이를 만들고, 가까우면 맞아요', () {
    final run = floor2();
    rooms.goToRoom(run, RoomType.boss);
    final giant = run.boss!;
    run.player.pos = giant.pos + const Vec(0, 20);
    final before = run.souls.current;
    var sawRaise = false;
    for (var i = 0; i < 60 * 6 && !run.puddles.any((p) => p.big); i++) {
      run.update(1 / 60, GameInput());
      sawRaise |= giant.state == EnemyState.crouch;
      run.player.pos = giant.pos + const Vec(0, 20);
    }
    expect(sawRaise, isTrue);
    expect(run.puddles.where((p) => p.big), isNotEmpty);
    expect(run.souls.current, lessThan(before));
  });

  test('박쥐 화부: 2층 올빼미 상점방 구석에서 영혼 1칸을 재로 바꿔 주고, 영혼이 1칸이면 안 바꿔요', () {
    final run = floor2();
    rooms.goToRoom(run, RoomType.owlShop);
    expect(run.decor.any((d) => d.sprite == RoomDecor.batSprite), isTrue);
    run.player.pos = run.batPos! + const Vec(16, 4);
    expect(run.nearbyInteractable, Interactable.bat);
    final souls0 = run.souls.current, ash0 = run.ashCarried;
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.souls.current, souls0 - 1);
    expect(run.ashCarried, ash0 + Tuning.batAshPerSoul);
    run.souls.current = 1;
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.souls.current, 1);
    expect(run.ashCarried, ash0 + Tuning.batAshPerSoul);
  });

  test('촛농 거인 돌진 → 내려치기 연계: 움츠림 신호 뒤 달리고, 끝나면 0.7초 신호 뒤 그 자리에서 내려쳐요', () {
    final run = floor2();
    rooms.goToRoom(run, RoomType.boss);
    final giant = run.boss!;
    final seen = <EnemyState>[];
    var comboSlams = 0;
    for (var i = 0; i < 60 * 14 && comboSlams == 0; i++) {
      run.update(1 / 60, GameInput());
      run.souls.current = run.souls.max;
      if (seen.isEmpty || seen.last != giant.state) seen.add(giant.state);
      if (giant.state == EnemyState.recover && giant.justSlammed && giant.comboSlam) comboSlams++;
    }
    expect(seen, containsAllInOrder([EnemyState.windup, EnemyState.charge, EnemyState.crouch, EnemyState.recover]));
    expect(comboSlams, 1);
    expect(EnemyKind.giantComboSlamSeconds, greaterThanOrEqualTo(0.6), reason: '돌진 뒤 피할 틈');
  });

  test('촛농 거인 내려치기는 촛농 덩이 3개를 던지고, 떨어진 곳에 웅덩이가 생겨요', () {
    final run = floor2();
    rooms.goToRoom(run, RoomType.boss);
    final giant = run.boss!;
    var maxGlobs = 0;
    for (var i = 0; i < 60 * 8; i++) {
      run.update(1 / 60, GameInput());
      run.souls.current = run.souls.max;
      final n = run.bones.where((b) => b.glob).length;
      if (n > maxGlobs) maxGlobs = n;
    }
    expect(maxGlobs, 3);
    expect(giant.isDead, isFalse);
  });

  test('활 너프: 피해 ×0.55, 간격 ×1.25. 그래도 1층은 활로 깰 만해요', () {
    expect(Weapon.bow.damageMultiplier, 0.55);
    expect(Weapon.bow.intervalMultiplier, 1.25);
    for (final c in Character.values) {
      final run = FloorRun.start(seed: 7, character: c);
      run.player.weapon = Weapon.bow;
      final perShot = run.attackDamage;
      // 그을음 쥐는 2발 안에, 쥐 왕(체력 12)은 쉬지 않고 쏘면 15초 안에 쓰러뜨려요.
      expect((EnemyKind.sootRat.hp / perShot).ceil(), lessThanOrEqualTo(2), reason: c.name);
      expect((EnemyKind.sootRatKing.hp / perShot).ceil() * run.attackInterval, lessThan(15), reason: c.name);
    }
  });
}
