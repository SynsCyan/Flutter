// 데모 1층 특수방: 보물방·올빼미 상점방·함정 방·짙은 안개 방
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/owl_figurine.dart';
import 'package:hello_world/domain/game/relic.dart';
import 'package:hello_world/domain/game/room_layout.dart';
import 'package:hello_world/domain/game/special_rooms.dart';
import 'package:hello_world/domain/game/tuning.dart';

/// 시작 방에서 [target] 방까지 가는 문 순서.
List<Dir> pathTo(FloorMap m, Cell target) {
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
  var c = target;
  while (c != FloorMap.startCell) {
    final (p, d) = prev[c]!;
    path.insert(0, d);
    c = p;
  }
  return path;
}

/// 1층 무기방(지도 밖 시작 화면)의 문으로 나가서 빈 시작 방으로 들어가요.
void leaveWeaponRoom(FloorRun run) {
  if (run.room != run.weaponRoom) return;
  final d = run.weaponRoom.doors.single;
  run.player.pos = run.layout.entryPoint(d);
  final input = GameInput()..move = Vec(d.dx.toDouble(), d.dy.toDouble());
  for (var i = 0; i < 60 && run.room == run.weaponRoom; i++) {
    run.update(1 / 60, input);
  }
  expect(run.room, run.map.start, reason: '무기방 문으로 시작 방에 들어가요');
}

/// 적을 치우고 문 바로 안쪽에서 문으로 들어가요(함정은 건너뛰어요).
void goToRoom(FloorRun run, RoomType type) {
  leaveWeaponRoom(run);
  final target = run.map.rooms.values.firstWhere((r) => r.type == type).cell;
  for (final d in pathTo(run.map, target)) {
    for (final e in run.enemies) {
      e.hp = 0;
    }
    run.update(1 / 60, GameInput());
    run.souls.current = run.souls.max;
    final before = run.room;
    run.player.pos = run.layout.entryPoint(d);
    final input = GameInput()..move = Vec(d.dx.toDouble(), d.dy.toDouble());
    for (var i = 0; i < 60 && run.room == before; i++) {
      run.update(1 / 60, input);
    }
    expect(run.room, isNot(before), reason: '$d 문으로 못 나갔어요');
  }
  expect(run.room.type, type);
}

void idle(FloorRun run, double seconds) {
  for (var i = 0; i < (seconds * 60).round(); i++) {
    run.update(1 / 60, GameInput());
  }
}

void main() {
  test('보물방: 상자를 열면 기름 +40과 재 5, 예시 유물 하나, 한 번만', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.treasure);
    expect(run.enemies, isEmpty);
    expect(run.doorsOpen, isTrue);
    run.lantern.oil = 30;
    final ash = run.ashCarried;
    run.player.pos = run.chestPos! + const Vec(0, 14);
    expect(run.specialAction, SpecialAction.select);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.relics, hasLength(1), reason: '예시 유물 하나가 나와요');
    final bonus = run.relics.contains(Relic.bigOilCan) ? Tuning.bigOilCanBonus : 0;
    // 재 주머니는 상자의 재를 받은 다음에 얻으니, 이 상자의 재는 그대로 5예요.
    expect(run.lantern.oil, closeTo(30 + Tuning.treasureOil + bonus, 0.1));
    expect(run.ashCarried, ash + Tuning.treasureAsh);
    expect(run.chestPos, isNull, reason: '열린 상자는 다시 못 열어요');
    expect(run.specialAction, SpecialAction.dodge);
  });

  test('재를 모으는 주머니: 재 1개씩 5번 주우면 6개', () {
    final run = FloorRun.start(seed: 3);
    Relic.ashPouch.apply(run.lantern, run.souls, run.boosts);
    final ash = run.ashCarried;
    for (var i = 0; i < 5; i++) {
      run.drops.add(Drop(DropKind.ash, run.player.pos, 1));
      run.update(1 / 60, GameInput());
    }
    expect(run.ashCarried, ash + 6);
  });

  test('가벼운 장화: 같은 시간에 8% 더 멀리 가요', () {
    double walk(bool boots) {
      final run = FloorRun.start(seed: 3);
      if (boots) Relic.lightBoots.apply(run.lantern, run.souls, run.boosts);
      final start = run.player.pos;
      final input = GameInput()..move = const Vec(1, 0);
      for (var i = 0; i < 10; i++) {
        run.update(1 / 60, input);
      }
      return run.player.pos.distanceTo(start);
    }

    final plain = walk(false);
    expect(walk(true), closeTo(plain * 1.08, 0.01));
  });

  test('올빼미 상점 피규어: 처음엔 비매품 대사, 상점 창이 아니면 아무 말 없음', () {
    final run = FloorRun.start(seed: 3);
    expect(run.tapFigurine(OwlFigurine.weepingCandle), isNull);
    goToRoom(run, RoomType.owlShop);
    run.player.pos = run.owlPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.phase, RunPhase.shopMenu);
    expect(run.owlLine, isNull);

    final ash = run.ashCarried;
    expect(run.tapFigurine(OwlFigurine.weepingCandle), OwlFigurine.notForSale);
    expect(run.tapFigurine(OwlFigurine.faceLantern), OwlFigurine.notForSale);
    final again = run.tapFigurine(OwlFigurine.faceLantern)!;
    expect(OwlFigurine.faceLantern.lines, contains(again));
    expect(again, isNot(OwlFigurine.notForSale), reason: '같은 말을 연달아 하지 않아요');
    expect(run.owlLine, again);
    expect(run.ashCarried, ash, reason: '피규어는 팔지 않아요');
  });

  test('수집가 올빼미: 가진 유물을 재 5개에 팔면 효과가 바로 사라져요', () {
    final run = FloorRun.start(seed: 3);
    for (final r in [Relic.bigOilCan, Relic.lightBoots]) {
      run.relics.add(r);
      r.apply(run.lantern, run.souls, run.boosts);
    }
    expect(run.sellRelic(Relic.bigOilCan), isFalse, reason: '상점 창에서만 팔아요');
    goToRoom(run, RoomType.owlShop);
    run.player.pos = run.owlPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.phase, RunPhase.shopMenu);

    final ash = run.ashCarried;
    expect(run.sellRelic(Relic.bigOilCan), isTrue);
    expect(run.ashCarried, ash + Tuning.relicSellPrice);
    expect(run.relics, {Relic.lightBoots});
    expect(run.lantern.maxOil, Tuning.oilMax);
    expect(run.lantern.oil, lessThanOrEqualTo(Tuning.oilMax));
    expect(run.sellRelic(Relic.bigOilCan), isFalse, reason: '이미 판 유물');
    expect(run.sellRelic(Relic.lightBoots), isTrue);
    expect(run.boosts.moveScale, closeTo(1, 1e-9));
    expect(run.relics, isEmpty);
  });

  test('올빼미 상점: 대화하면 상점 창, 재 10 = 기름 +50, 재 15 = 영혼 1칸', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.owlShop);
    run.player.pos = run.owlPos! + const Vec(0, 14);
    expect(run.specialAction, SpecialAction.talk);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.phase, RunPhase.shopMenu);

    run.ashCarried = 20;
    run.lantern.oil = 30;
    run.souls.current = 3;
    expect(run.buy(ShopItem.oil), isTrue);
    expect(run.lantern.oil, closeTo(80, 0.1));
    expect(run.ashCarried, 10);
    expect(run.buy(ShopItem.soulShard), isFalse, reason: '재가 모자라요');
    run.ashCarried = 15;
    expect(run.buy(ShopItem.soulShard), isTrue);
    expect(run.souls.current, 4);
    expect(run.ashCarried, 0);
    run.closeShop();
    expect(run.phase, RunPhase.playing);
  });

  test('짙은 안개 방: 기름이 2배로 닳아요', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.fog);
    expect(run.room.type.isDark, isTrue);
    run.enemies.clear();
    run.lantern.oil = 50;
    idle(run, 2);
    expect(run.lantern.oil, closeTo(50 - Tuning.oilDrainPerSecond * 2 * 2, 0.05));
    expect(run.oilDrainMultiplier, 2);
  });

  test('함정 방: 가시에 찔리고, 무너진 바닥에 떨어지면 안전한 자리로 돌아와요', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.trap);
    expect(run.room.lootSide, isNot(0));
    expect(run.room.trapLoot, isNotNull);
    run.enemies.clear();
    idle(run, 1.5); // 들어올 때 무적이 끝나도록

    // 가시: 올라와 있을 때 밟으면 영혼 1칸
    while (!run.spikeUp(4)) {
      run.update(1 / 60, GameInput());
    }
    run.souls.current = 5;
    run.player.pos = RoomLayout.centerOf(4, 3);
    run.update(1 / 60, GameInput());
    expect(run.souls.current, 4);

    // 무너지는 바닥: 0.7초 서 있으면 떨어져요
    idle(run, 1.2);
    final safe = RoomLayout.centerOf(6, 3);
    run.player.pos = safe;
    run.update(1 / 60, GameInput());
    run.souls.current = 5;
    run.player.pos = RoomLayout.centerOf(7, 3);
    idle(run, 0.5);
    expect(run.souls.current, 5, reason: '0.7초 전에는 아직 안 무너져요');
    expect(run.isCracking(7, 3), isTrue);
    idle(run, 0.3);
    expect(run.souls.current, 4);
    expect(run.isPit(7, 3), isTrue);
    expect(run.player.pos.distanceTo(safe), lessThan(1));
    idle(run, Tuning.pitSeconds + 0.1);
    expect(run.isPit(7, 3), isFalse, reason: '구멍은 3초 뒤 메워져요');
  });

  test('함정 방 끝: 기름 샘이면 기름 가득, 보상 상자면 기름 +30 또는 재 5', () {
    final seen = <TrapLoot>{};
    for (var seed = 1; seed < 12 && seen.length < 2; seed++) {
      final run = FloorRun.start(seed: seed);
      goToRoom(run, RoomType.trap);
      run.enemies.clear();
      run.update(1 / 60, GameInput()); // 쥐가 없으니 문이 열려요(잠긴 방에선 특수키가 구르기)
      final loot = run.room.trapLoot!;
      seen.add(loot);
      run.lantern.oil = 20;
      final ash = run.ashCarried;
      run.player.pos = run.trapLootPos! + const Vec(0, 14);
      expect(run.specialAction, SpecialAction.select);
      run.update(1 / 60, GameInput()..pressSpecial());
      expect(run.room.lootTaken, isTrue);
      expect(run.trapLootPos, isNull);
      if (loot == TrapLoot.oilSpring) {
        expect(run.lantern.oil, closeTo(Tuning.oilMax, 0.1));
      } else {
        final gotOil = run.lantern.oil > 40;
        final gotAsh = run.ashCarried == ash + Tuning.trapChestAsh;
        expect(gotOil != gotAsh, isTrue, reason: '둘 중 하나만');
      }
    }
    expect(seen, TrapLoot.values.toSet());
  });

  test('특수키: 문이 잠긴 방에서는 물건 옆이어도 구르기, 적을 다 잡아 문이 열리면 선택', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.trap);
    expect(run.doorsOpen, isFalse, reason: '함정 방 쥐가 있어서 문이 잠겨요');
    run.player.pos = run.trapLootPos! + const Vec(0, 14);
    expect(run.specialAction, SpecialAction.dodge);
    run.enemies.clear();
    run.update(1 / 60, GameInput());
    expect(run.doorsOpen, isTrue);
    expect(run.specialAction, SpecialAction.select);
  });
}
