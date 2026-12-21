import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/room_layout.dart';

void main() {
  RoomLayout boss(Dir door) {
    final node = RoomNode(const Cell(3, 3), RoomType.boss)..doors.add(door);
    return RoomLayout.build(node);
  }

  test('보스방 계단 문은 위쪽 벽 가운데에 생겨요', () {
    final l = boss(Dir.down);
    expect(l.stairsDoorTile, (x: l.width ~/ 2, y: 0));
  });

  test('위쪽 문으로 들어온 보스방은 계단 문을 옆으로 비켜 열어요', () {
    final l = boss(Dir.up);
    expect(l.stairsDoorTile.y, 0);
    expect(l.stairsDoorTile.x, isNot(l.doorTiles[Dir.up]!.x));
    expect(l.tiles[1][l.stairsDoorTile.x], Tile.floor, reason: '문 앞은 걸어갈 수 있는 바닥이에요');
  });
}
