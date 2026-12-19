// 첫 테스트 후기(12/19) 고친 것들: 몹 자리, 문 인식, 떨어진 뒤 자리, 방 정리 보상, 아이템 드는 포즈
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/enemy.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/room_layout.dart';
import 'package:hello_world/domain/game/tuning.dart';

import 'special_rooms_test.dart' show goToRoom, idle, leaveWeaponRoom;

void main() {
  test('몹은 들어온 문 앞 5칸 안에 안 나와요(수는 그대로)', () {
    for (var v = 0; v < 8; v++) {
      final node = RoomNode(const Cell(0, 0), RoomType.graveyard)..doors.addAll(Dir.values);
      final layout = RoomLayout.build(node, variant: v);
      for (final d in Dir.values) {
        final entry = layout.entryPoint(d);
        final moved = layout.spawnsAwayFrom(entry);
        expect(moved.length, layout.spawns.length);
        for (final s in moved) {
          expect(RoomLayout.centerOf(s.x, s.y).distanceTo(entry), greaterThanOrEqualTo(Tuning.spawnSafeTiles * tileSize),
              reason: '틀 $v, $d 문');
          expect(layout.tileAt(s.x, s.y), Tile.floor);
        }
        expect(moved.map((s) => s.y * 100 + s.x).toSet().length, moved.length, reason: '두 마리가 같은 칸에 겹치지 않아요');
      }
    }
  });

  test('그을음 쥐만 2칸/초로 낮췄어요(나머지는 그대로)', () {
    expect(EnemyKind.sootRat.tilesPerSecond, 2);
    expect(EnemyKind.waxBlob.tilesPerSecond, 1.0);
    expect(EnemyKind.sootRatKing.tilesPerSecond, 1.3);
    expect(EnemyKind.ratDashTiles, 7);
    expect(EnemyKind.kingChargeTiles, 8);
  });

  test('문: 옆으로 반 칸 넘게 어긋나도 문 쪽으로 밀면 들어가요', () {
    final run = FloorRun.start(seed: 7);
    leaveWeaponRoom(run);
    final d = run.room.doors.first;
    final before = run.room;
    final entry = run.layout.entryPoint(d);
    // 문 줄에서 옆으로 0.7칸 어긋난 자리
    final side = d.dx != 0 ? const Vec(0, 0.7 * tileSize) : const Vec(0.7 * tileSize, 0);
    run.player.pos = entry + side;
    final input = GameInput()..move = Vec(d.dx.toDouble(), d.dy.toDouble());
    for (var i = 0; i < 60 && run.room == before; i++) {
      run.update(1 / 60, input);
    }
    expect(run.room, isNot(before));
  });

  test('문: 벽을 따라 옆으로 걸으면 문 옆을 지나도 안 넘어가요', () {
    final run = FloorRun.start(seed: 7);
    leaveWeaponRoom(run);
    final d = run.room.doors.first;
    final before = run.room;
    final entry = run.layout.entryPoint(d);
    run.player.pos = entry + (d.dx != 0 ? const Vec(0, -2 * tileSize) : const Vec(-2 * tileSize, 0));
    final input = GameInput()..move = d.dx != 0 ? const Vec(0, 1) : const Vec(1, 0);
    for (var i = 0; i < 40; i++) {
      run.update(1 / 60, input);
    }
    expect(run.room, before);
  });

  test('함정 방: 무너진 바닥에 걸친 자리는 안전한 자리로 안 치고, 떨어진 뒤 바로 움직일 수 있어요', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.trap);
    run.enemies.clear();
    idle(run, 1.6);
    run.player.pos = RoomLayout.centerOf(6, 3);
    run.update(1 / 60, GameInput());
    // 무너지는 바닥(7,3)에 몸이 걸친 자리
    run.player.pos = RoomLayout.centerOf(6, 3) + const Vec(10, 0);
    run.update(1 / 60, GameInput());
    run.player.pos = RoomLayout.centerOf(7, 3);
    idle(run, 0.8);
    expect(run.isPit(7, 3), isTrue);
    final back = run.player.pos;
    expect(back.distanceTo(RoomLayout.centerOf(6, 3)), lessThan(1), reason: '걸친 자리가 아니라 몸 전체가 바닥 위였던 자리로');
    idle(run, Tuning.invulnerableSeconds);
    final start = run.player.pos;
    final input = GameInput()..move = const Vec(0, 1);
    for (var i = 0; i < 20; i++) {
      run.update(1 / 60, input);
    }
    expect(run.player.pos.distanceTo(start), greaterThan(4), reason: '구멍이 메워지기 전에도 움직여요');
  });

  test('방 정리 보상: 적이 있던 방을 다 깨면 가끔(25%) 영혼 1칸이 떨어져요', () {
    var souls = 0;
    const tries = 80;
    for (var seed = 1; seed <= tries; seed++) {
      final run = FloorRun.start(seed: seed);
      leaveWeaponRoom(run);
      final d = run.room.doors.first;
      run.player.pos = run.layout.entryPoint(d);
      final input = GameInput()..move = Vec(d.dx.toDouble(), d.dy.toDouble());
      final before = run.room;
      for (var i = 0; i < 60 && run.room == before; i++) {
        run.update(1 / 60, input);
      }
      if (run.enemies.isEmpty || run.room.type == RoomType.boss) continue;
      for (final e in run.enemies) {
        e.hp = 0;
      }
      run.update(1 / 60, GameInput());
      if (run.drops.any((x) => x.kind == DropKind.soulShard)) souls++;
    }
    expect(souls, inInclusiveRange(8, 35));
  });

  test('아이템 얻는 포즈: 보물 상자를 열면 잠깐 머리 위로 들고 멈춰요', () {
    final run = FloorRun.start(seed: 5);
    goToRoom(run, RoomType.treasure);
    run.player.pos = run.chestPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.player.isPickingUp, isTrue);
    expect(run.player.pickupShow, isNotNull);
    final at = run.player.pos;
    final input = GameInput()..move = const Vec(0, 1);
    for (var i = 0; i < 20; i++) {
      run.update(1 / 60, input);
    }
    expect(run.player.pos, at, reason: '드는 동안은 멈춰요');
    for (var i = 0; i < 60; i++) {
      run.update(1 / 60, input);
    }
    expect(run.player.isPickingUp, isFalse);
    expect(run.player.pos.distanceTo(at), greaterThan(4));
  });

  test('무기방은 지도 밖 시작 화면: 출구 1개, 문을 지나면 바둑판 한가운데 빈 시작 방(12/19 맵 구조)', () {
    for (var seed = 1; seed <= 20; seed++) {
      final run = FloorRun.start(seed: seed);
      expect(run.room.type, RoomType.weapon);
      expect(run.onMap, isFalse, reason: '미니맵에 안 나와요');
      expect(run.layout.doorTiles.length, 1, reason: '출구는 하나');
      expect(run.map.rooms.values.where((r) => r.type == RoomType.weapon), isEmpty);
      leaveWeaponRoom(run);
      expect(run.room.cell, FloorMap.startCell);
      expect(run.room.type, RoomType.start);
      expect(run.enemies, isEmpty);
      expect(run.doorsOpen, isTrue);
      expect(run.map.rooms.length, Tuning.floor1Rooms + 1);
    }
  });

  test('보스방은 38×11칸이고 카메라가 주인공을 따라가요(12/19 맵 구조)', () {
    final run = FloorRun.start(seed: 11);
    goToRoom(run, RoomType.boss);
    expect(run.layout.width, 38);
    expect(run.layout.height, 11);
    expect(run.boss, isNotNull);
  });

  test('함정 방: 무너지는 바닥에 몸이 걸친 채 바닥이 꺼져도 끼지 않고 움직여요(12/19 둘째 후기)', () {
    final run = FloorRun.start(seed: 3);
    goToRoom(run, RoomType.trap);
    run.enemies.clear();
    idle(run, 1.6);
    // 무너지는 바닥(7,3) 한가운데에 서서 금이 가게 한 뒤, 옆 바닥(6,3)으로 반쯤 비켜서요.
    run.player.pos = RoomLayout.centerOf(7, 3);
    run.update(1 / 60, GameInput());
    expect(run.isCracking(7, 3), isTrue);
    run.player.pos = RoomLayout.centerOf(6, 3) + const Vec(4, 0); // 몸 오른쪽이 (7,3)에 걸쳐 있어요
    idle(run, 0.8);
    expect(run.isPit(7, 3), isTrue);
    final at = run.player.pos;
    expect(at.distanceTo(RoomLayout.centerOf(6, 3) + const Vec(4, 0)), lessThan(1), reason: '한가운데가 바닥이라 안 떨어져요');
    final input = GameInput()..move = const Vec(-1, 0);
    for (var i = 0; i < 10; i++) {
      run.update(1 / 60, input);
    }
    expect(run.player.pos.x, lessThan(at.x - 4), reason: '걸쳐 있어도 끼지 않아요');
    // 구멍으로 걸어 들어가면 떨어져요.
    final souls = run.souls.current;
    run.player.pos = RoomLayout.centerOf(7, 3);
    run.update(1 / 60, GameInput());
    expect(run.souls.current, souls - 1);
  });

  test('올빼미 상점: 유물 하나를 재 20에 팔아요, 한 번만(12/19)', () {
    final run = FloorRun.start(seed: 5);
    goToRoom(run, RoomType.owlShop);
    expect(run.shopRelic, isNotNull);
    expect(run.relics.contains(run.shopRelic), isFalse);
    run.ashCarried = Tuning.shopRelicPrice + 3;
    run.player.pos = run.owlPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.phase, RunPhase.shopMenu);
    final r = run.shopRelic!;
    expect(run.buyShopRelic(), isTrue);
    expect(run.relics, contains(r));
    expect(run.ashCarried, 3);
    expect(run.buyShopRelic(), isFalse, reason: '한 번만 팔아요');
  });

  test('영혼을 주울 때는 드는 포즈가 없어요(유물·무기만)', () {
    final run = FloorRun.start(seed: 7);
    run.drops.add(Drop(DropKind.soulShard, run.player.pos, 1));
    run.souls.current = 3;
    run.update(1 / 60, GameInput());
    expect(run.souls.current, 4);
    expect(run.player.isPickingUp, isFalse);
  });

  test('불꽃 던지기는 1초에 한 번만(난사 막기, 12/19 셋째 후기)', () {
    final run = FloorRun.start(seed: 7);
    final oil = run.lantern.oil;
    run.update(1 / 60, GameInput()..pressFlame());
    expect(run.projectiles.length, 1);
    for (var i = 0; i < 10; i++) {
      run.update(1 / 60, GameInput()..pressFlame());
    }
    expect(run.projectiles.length, lessThanOrEqualTo(1), reason: '1초 안에 다시 눌러도 안 나가요');
    expect(run.lantern.oil, greaterThan(oil - 1.5), reason: '기름도 한 번만 써요');
    idle(run, Tuning.flameCooldownSeconds);
    run.update(1 / 60, GameInput()..pressFlame());
    expect(run.flameCooldown, greaterThan(0), reason: '1초 뒤엔 다시 던져요');
  });
}
