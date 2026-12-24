import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/altar.dart';
import 'package:hello_world/domain/game/enemy.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/room_layout.dart';
import 'package:hello_world/domain/game/tuning.dart';
import 'package:hello_world/domain/game/weapon.dart';

import 'special_rooms_test.dart' show leaveWeaponRoom;

/// 문 쪽으로 걸어가서 옆방으로 넘어가요.
void walkThroughDoor(FloorRun run, Dir d) {
  final before = run.room;
  final input = GameInput()..move = Vec(d.dx.toDouble(), d.dy.toDouble());
  var last = run.player.pos;
  var stuck = 0;
  var sidestep = 0;
  for (var i = 0; i < 600 && run.room == before; i++) {
    // 문 가운데 줄로 맞춰 가요. 받침대 같은 물건에 막히면 잠깐 옆으로 비켜 가요.
    final door = run.layout.doorTiles[d]!;
    final target = RoomLayout.centerOf(door.x, door.y);
    final to = (target - run.player.pos).normalized;
    input.move = sidestep > 0 ? (to + to.perpendicular * 1.5).normalized : to;
    if (sidestep > 0) sidestep--;
    run.update(1 / 60, input);
    stuck = run.player.pos.distanceTo(last) < 0.2 && !run.player.isPickingUp ? stuck + 1 : 0;
    last = run.player.pos;
    if (stuck > 8) sidestep = 25;
  }
  expect(run.room, isNot(before), reason: '$d 문으로 못 나갔어요');
}

/// 시작 방에서 보스방까지 가는 문 순서.
List<Dir> pathToBoss(FloorMap m) {
  final prev = <Cell, (Cell, Dir)>{};
  final queue = [FloorMap.startCell];
  final seen = {FloorMap.startCell};
  while (queue.isNotEmpty) {
    final c = queue.removeAt(0);
    for (final d in m.rooms[c]!.doors) {
      final n = c.step(d);
      if (seen.add(n)) {
        prev[n] = (c, d);
        queue.add(n);
      }
    }
  }
  final path = <Dir>[];
  var c = m.boss.cell;
  while (c != FloorMap.startCell) {
    final (p, d) = prev[c]!;
    path.insert(0, d);
    c = p;
  }
  return path;
}

void main() {
  test('무기방에서 시작: 적 없음, 문 열림, 밝음, 받침대에 양손검', () {
    final run = FloorRun.start(seed: 7);
    expect(run.room.type, RoomType.weapon);
    expect(run.enemies, isEmpty);
    expect(run.doorsOpen, isTrue);
    expect(run.room.type.isDark, isFalse);
    expect(run.player.weapon, Weapon.oneHandSword);
    expect(run.pedestalWeapon, Weapon.twoHandSword);
  });

  test('받침대에서 특수키 = 선택: 양손검으로 바꾸면 불꽃 던지기가 꺼지고 공격이 느려져요', () {
    final run = FloorRun.start(seed: 7);
    run.player.pos = run.pedestalPos! + const Vec(0, 14);
    expect(run.specialAction, SpecialAction.select);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.player.weapon, Weapon.twoHandSword);
    expect(run.flameAvailable, isFalse);
    expect(run.attackInterval, closeTo(0.56, 1e-9));
    expect(run.attackDamage, closeTo(1.5, 1e-9));
    // 다시 누르면 되돌려요.
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.player.weapon, Weapon.oneHandSword);
  });

  test('전투 중 특수키 = 짧은 옆걸음 1칸, 그동안 무적', () {
    final run = FloorRun.start(seed: 7);
    run.player.pos = run.layout.center + const Vec(0, 16);
    final start = run.player.pos;
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.souls.isInvulnerable, isTrue);
    for (var i = 0; i < 20; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.player.pos.distanceTo(start), closeTo(tileSize, 3));
  });

  test('묘지 방에 들어가면 문이 닫히고, 적을 다 잡으면 열려요', () {
    final run = FloorRun.start(seed: 7);
    leaveWeaponRoom(run);
    final d = run.room.doors.first;
    walkThroughDoor(run, d);
    expect(run.room.type.hasEnemies, isTrue, reason: '묘지·안개·함정·보스방은 적이 있어요');
    expect(run.enemies, isNotEmpty);
    expect(run.doorsOpen, isFalse);
    expect(run.room.type.isDark, isTrue);
    for (final e in run.enemies) {
      e.hp = 0;
    }
    run.update(1 / 60, GameInput());
    expect(run.doorsOpen, isTrue);
    expect(run.room.cleared, isTrue);
    expect(run.drops.where((x) => x.kind == DropKind.ash), isNotEmpty);
    for (var i = 0; i < 120; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.ashCarried, greaterThan(0), reason: '방을 깨면 재가 날아와요');
  });

  test('한손검 앞쪽 반원 베기: 앞의 쥐는 맞고 뒤의 쥐는 안 맞아요', () {
    final run = FloorRun.start(seed: 7);
    run.player.pos = run.layout.center + const Vec(-16, 16);
    run.player.facing = const Vec(1, 0);
    final front = Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(18, 0));
    final back = Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(-20, 0));
    run.enemies.addAll([front, back]);
    run.update(1 / 60, GameInput()..attackHeld = true);
    expect(front.hp, lessThan(EnemyKind.waxBlob.hp));
    expect(back.hp, EnemyKind.waxBlob.hp);
  });

  test('불꽃 던지기: 기름 1을 쓰고 1 피해', () {
    final run = FloorRun.start(seed: 7);
    run.player.pos = run.layout.center + const Vec(-24, 16);
    final blob = Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(40, 0));
    run.enemies.add(blob);
    final oil = run.lantern.oil;
    run.update(1 / 60, GameInput()..pressFlame());
    expect(run.lantern.oil, closeTo(oil - 1 - Tuning.oilDrainPerSecond / 60, 0.01));
    for (var i = 0; i < 30; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(blob.hp, anyOf(2, 1), reason: '1 피해(치명타면 2)');
  });

  test('영혼 버튼 1초 길게 누르기 = 영혼 1칸 → 기름 +30', () {
    final run = FloorRun.start(seed: 7);
    run.lantern.oil = 40;
    final input = GameInput()..soulHeld = true;
    for (var i = 0; i < 62; i++) {
      run.update(1 / 60, input);
    }
    expect(run.souls.current, 4);
    expect(run.lantern.oil, greaterThan(68), reason: '40 + 30에서 1초 동안 닳은 기름(1)을 빼요');
  });

  test('기름 0이면 15초 뒤 공포로 영혼 1칸을 잃어요', () {
    final run = FloorRun.start(seed: 7);
    run.lantern.oil = 0;
    for (var i = 0; i < 15 * 60 + 5; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.souls.current, 4);
  });

  test('영혼이 0이 되면 끝나고 들고 있던 재를 잃어요', () {
    final run = FloorRun.start(seed: 7);
    run.ashCarried = 7;
    run.souls.current = 1;
    run.enemies.add(Enemy(EnemyKind.sootRat, run.player.pos));
    for (var i = 0; i < 300 && run.phase == RunPhase.playing; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.phase, RunPhase.dead);
    expect(run.ashCarried, 0);
    expect(run.ashLostOnDeath, 7);
  });

  test('무기방 → 보스방 끝까지: 쥐 왕을 이기면 제단, 특성 고르면 계단, 계단 = 1층 클리어', () {
    var offered = 0;
    final run = FloorRun.start(seed: 11, onAshOffered: (n) => offered += n);
    walkThroughDoor(run, run.weaponRoom.doors.single); // 무기방(지도 밖) → 빈 시작 방
    expect(run.room, run.map.start);
    for (final d in pathToBoss(run.map)) {
      walkThroughDoor(run, d);
      if (run.room.type != RoomType.boss) {
        for (final e in run.enemies) {
          e.hp = 0;
        }
        run.update(1 / 60, GameInput());
        expect(run.doorsOpen, isTrue);
      }
    }
    expect(run.room.type, RoomType.boss);
    final king = run.boss!;
    expect(king.hp, 12);
    expect(run.doorsOpen, isFalse);

    // 쥐 왕은 1.5초 웅크린 뒤 돌진해요.
    for (var i = 0; i < 60 * 3 && king.state != EnemyState.crouch; i++) {
      run.souls.current = 5;
      run.update(1 / 60, GameInput());
    }
    expect(king.state, EnemyState.crouch);
    expect(king.isTelegraphing, isTrue);

    king.hp = 0;
    run.update(1 / 60, GameInput());
    expect(run.bossAlive, isFalse);
    expect(run.altar, isNotNull);
    expect(run.altar!.offeredTraits.length, 2);
    expect(run.stairsPos, isNull, reason: '특성을 고르기 전엔 계단이 닫혀 있어요');
    for (var i = 0; i < 180; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.ashCarried, greaterThanOrEqualTo(10));

    run.player.pos = run.altarPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.phase, RunPhase.altarMenu);
    run.lantern.oil = 20;
    expect(run.takeAltarReward(AltarReward.fullOil), isTrue);
    expect(run.lantern.oil, 100);
    expect(run.takeAltarReward(AltarReward.soul), isFalse, reason: '보상은 하나만');
    final carried = run.ashCarried;
    expect(run.offerAsh(), carried);
    expect(offered, carried);
    expect(run.chooseTrait(run.altar!.offeredTraits.first), isTrue);
    run.closeAltarMenu();
    expect(run.stairsPos, isNotNull);

    // 계단 문은 보스방 위쪽 벽에 생기고(12/21), 그 앞으로 걸어가면 다음 층으로 가요.
    final door = run.layout.stairsDoorTile;
    expect(door.y, 0);
    expect(run.layout.doorTiles.values.contains(door), isFalse, reason: '들어온 문과 겹치지 않아요');
    run.player.pos = run.stairsPos! + const Vec(0, 6);
    for (var i = 0; i < 30 && run.phase != RunPhase.cleared; i++) {
      run.update(1 / 60, GameInput()..move = const Vec(0, -1));
    }
    expect(run.phase, RunPhase.cleared);

    // 12/23 "데모 끝" 화면에 보여 줄 기록
    final summary = run.summary;
    expect(summary.kills, greaterThan(1), reason: '방마다 쓰러뜨린 적과 쥐 왕을 세요');
    expect(summary.ashOffered, carried);
    expect(summary.traits, hasLength(1));
    expect(summary.character.heroName, '루멘');
  });

  test('보스방에서 쥐 왕은 작은 쥐를 한 마리만 불러요', () {
    final run = FloorRun.start(seed: 11);
    leaveWeaponRoom(run);
    for (final d in pathToBoss(run.map)) {
      walkThroughDoor(run, d);
      for (final e in run.enemies.where((e) => !e.kind.isBoss)) {
        e.hp = 0;
      }
      run.update(1 / 60, GameInput());
    }
    for (var i = 0; i < 60 * 20; i++) {
      run.souls.current = 5;
      run.update(1 / 60, GameInput());
      expect(run.enemies.where((e) => !e.kind.isBoss).length, lessThanOrEqualTo(1));
    }
  });
}

