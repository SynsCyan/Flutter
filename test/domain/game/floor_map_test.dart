import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/room_layout.dart';

void main() {
  test('같은 시드는 같은 지도', () {
    final a = FloorGenerator.generate(seed: 42);
    final b = FloorGenerator.generate(seed: 42);
    expect(a.rooms.keys.toSet(), b.rooms.keys.toSet());
    expect(a.boss.cell, b.boss.cell);
  });

  test('시드 200개: 방 9개(빈 시작 방+8), 모두 이어짐, 보스는 먼 막다른 방', () {
    for (var seed = 0; seed < 200; seed++) {
      final m = FloorGenerator.generate(seed: seed);
      expect(m.rooms.length, 9, reason: 'seed $seed');
      expect(m.start.type, RoomType.start, reason: '무기방은 지도 밖 시작 화면이에요');
      for (final t in [RoomType.boss, RoomType.treasure, RoomType.owlShop]) {
        final r = m.rooms.values.firstWhere((r) => r.type == t);
        expect(r.doors.length, 1, reason: 'seed $seed: $t 입구는 1개');
      }
      expect(m.isFullyConnected, isTrue);
      final bosses = m.rooms.values.where((r) => r.type == RoomType.boss);
      expect(bosses.length, 1);
      expect(m.boss.doors.length, 1, reason: '보스방은 막다른 방');
      final dist = m.distancesFromStart();
      final far = dist.values.reduce((a, b) => a > b ? a : b);
      final deadEndMax = m.rooms.values
          .where((r) => r.doors.length == 1 && r.cell != FloorMap.startCell)
          .map((r) => dist[r.cell]!)
          .reduce((a, b) => a > b ? a : b);
      expect(dist[m.boss.cell], deadEndMax);
      expect(far, greaterThanOrEqualTo(dist[m.boss.cell]!));
      // 문은 항상 양쪽에 짝이 있어요.
      for (final r in m.rooms.values) {
        for (final d in r.doors) {
          expect(m.rooms[r.cell.step(d)]!.doors, contains(d.opposite));
        }
      }
    }
  });

  test('매 층 상점·보물·함정·보스방은 꼭 1개, 데모 1층은 안개방 1개, 나머지는 묘지 방', () {
    for (var seed = 0; seed < 200; seed++) {
      final m = FloorGenerator.generate(seed: seed);
      int count(RoomType t) => m.rooms.values.where((r) => r.type == t).length;
      expect(count(RoomType.weapon), 0, reason: 'seed $seed: 무기방은 지도 밖');
      expect(count(RoomType.start), 1);
      expect(count(RoomType.boss), 1);
      expect(count(RoomType.treasure), 1);
      expect(count(RoomType.owlShop), 1);
      expect(count(RoomType.trap), 1);
      expect(count(RoomType.fog), 1);
      expect(count(RoomType.graveyard), 3);
    }
    // 2층부터는 안개방이 0개 또는 1개(50%)
    final fogs = <int>{};
    for (var seed = 0; seed < 50; seed++) {
      final m = FloorGenerator.generate(seed: seed, floor: 2);
      final n = m.rooms.values.where((r) => r.type == RoomType.fog).length;
      expect(n, lessThanOrEqualTo(1));
      expect(m.rooms.values.where((r) => r.type == RoomType.owlShop).length, 1);
      fogs.add(n);
    }
    expect(fogs, {0, 1});
  });

  test('함정 방 틀은 19×11, 가시와 무너지는 바닥이 있고 문 자리는 안전해요', () {
    expect(RoomLayout.trapTemplate.length, 11);
    for (final row in RoomLayout.trapTemplate) {
      expect(row.length, 19);
    }
    final node = RoomNode(const Cell(3, 3), RoomType.trap)
      ..doors.addAll(Dir.values);
    final l = RoomLayout.build(node);
    final tiles = [for (var y = 0; y < 11; y++) for (var x = 0; x < 19; x++) l.tileAt(x, y)];
    expect(tiles, contains(Tile.spike));
    expect(tiles, contains(Tile.crumble));
    for (final d in Dir.values) {
      final p = l.entryPoint(d);
      expect(l.tileAt(p.x ~/ 16, p.y ~/ 16), Tile.floor, reason: '$d 문 안쪽은 바닥');
    }
    expect(l.spawns.length, 2, reason: '함정 방은 적을 적게');
  });

  test('보물방엔 상자, 상점방엔 올빼미, 둘 다 밝고 적이 없어요', () {
    final t = RoomLayout.build(RoomNode(const Cell(3, 3), RoomType.treasure)..doors.add(Dir.left));
    final o = RoomLayout.build(RoomNode(const Cell(3, 3), RoomType.owlShop)..doors.add(Dir.left));
    final f = RoomLayout.smallRoomFeatureTile();
    expect(t.tileAt(f.x, f.y), Tile.chest);
    expect(o.tileAt(f.x, f.y), Tile.owl);
    expect(RoomType.treasure.isDark, isFalse);
    expect(RoomType.owlShop.isDark, isFalse);
    expect(RoomType.fog.isDark, isTrue);
    expect(RoomType.trap.isDark, isTrue);
    expect(t.spawns, isEmpty);
  });

  test('방 크기: 보스방만 38×11(화면 두 장), 나머지는 19×11로 화면 한 장', () {
    for (final t in RoomType.values) {
      final s = RoomLayout.sizeFor(t);
      if (t == RoomType.boss) {
        expect(s, (w: 38, h: 11));
        continue;
      }
      expect(s, (w: 19, h: 11), reason: '$t');
      expect(s.w * 16, lessThanOrEqualTo(320));
      expect(s.h * 16, lessThanOrEqualTo(180));
    }
  });

  test('묘지 방 틀은 모두 19×11이고 가운데 길이 막히지 않아요', () {
    for (final t in RoomLayout.graveyardTemplates) {
      expect(t.length, 11);
      for (final row in t) {
        expect(row.length, 19);
      }
      for (var x = 1; x < 18; x++) {
        expect(t[5][x], isNot('G'));
      }
      for (var y = 1; y < 10; y++) {
        expect(t[y][9], isNot('G'));
      }
    }
    expect(RoomLayout.bossTemplate.length, 11);
    for (final row in RoomLayout.bossTemplate) {
      expect(row.length, 38);
    }
  });

  test('문은 이어진 쪽 벽 한가운데에 생겨요', () {
    final node = RoomNode(const Cell(3, 3), RoomType.graveyard)
      ..doors.addAll([Dir.left, Dir.up]);
    for (var v = 0; v < 8; v++) {
      final l = RoomLayout.build(node, variant: v);
      expect(l.tileAt(0, 5), Tile.door);
      expect(l.tileAt(9, 0), Tile.door);
      expect(l.tileAt(18, 5), Tile.wall);
      expect(l.spawns, isNotEmpty);
    }
  });
}
