// domain 계층: 층 지도와 지도 만들기(절차적 생성)
//
// 7×7 바둑판 한가운데(3,3)에 시작 방(1층은 무기방)을 놓고,
// 이미 있는 방에서 위·아래·왼쪽·오른쪽으로 한 칸씩 무작위로 뻗으며 방을 붙여요.
// 방이 정해진 수가 되면 멈추고, 시작 방에서 가장 먼 막다른 방을 보스방으로 정해요.
//
// 같은 시드(seed)를 넣으면 항상 같은 지도가 나와요. 버그 난 지도를 다시 만들어 볼 때 써요.
// 예) FloorGenerator.generate(seed: 42) 를 두 번 불러도 똑같은 지도.
import 'dart:collection';
import 'dart:math';

import 'geometry.dart';
import 'tuning.dart';

enum RoomType {
  weapon('무기방'),
  graveyard('묘지 방'),
  boss('보스방'),
  // 아래 방들은 다음 버전에서 넣어요.
  treasure('보물방'),
  owlShop('올빼미 상점방'),
  trap('함정 방'),
  fog('짙은 안개 방');

  final String koreanName;
  const RoomType(this.koreanName);

  /// 전투 방은 모두 어두워요. 무기방만 밝아요.
  bool get isDark => this != RoomType.weapon;
}

/// 바둑판 위의 칸 좌표.
class Cell {
  final int x;
  final int y;
  const Cell(this.x, this.y);

  Cell step(Dir d) => Cell(x + d.dx, y + d.dy);

  @override
  bool operator ==(Object other) => other is Cell && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x,$y)';
}

class RoomNode {
  final Cell cell;
  RoomType type;
  final Set<Dir> doors = {};
  bool visited = false;
  bool cleared = false;

  RoomNode(this.cell, this.type);
}

class FloorMap {
  static const int gridSize = 7;
  static const Cell startCell = Cell(3, 3);

  final int floor;
  final int seed;
  final Map<Cell, RoomNode> rooms;

  FloorMap({required this.floor, required this.seed, required this.rooms});

  RoomNode get start => rooms[startCell]!;
  RoomNode get boss => rooms.values.firstWhere((r) => r.type == RoomType.boss);

  RoomNode? neighbor(RoomNode room, Dir d) =>
      room.doors.contains(d) ? rooms[room.cell.step(d)] : null;

  /// 시작 방에서 각 방까지 몇 번 문을 지나야 하는지.
  Map<Cell, int> distancesFromStart() {
    final dist = <Cell, int>{startCell: 0};
    final queue = Queue<Cell>()..add(startCell);
    while (queue.isNotEmpty) {
      final c = queue.removeFirst();
      for (final d in rooms[c]!.doors) {
        final n = c.step(d);
        if (!dist.containsKey(n) && rooms.containsKey(n)) {
          dist[n] = dist[c]! + 1;
          queue.add(n);
        }
      }
    }
    return dist;
  }

  /// 시작 방에서 모든 방에 갈 수 있는지.
  bool get isFullyConnected => distancesFromStart().length == rooms.length;
}

class FloorGenerator {
  FloorGenerator._();

  /// [rooms]는 시작 방(무기방)을 뺀 방 개수예요. 1층 기본값 8개.
  ///
  /// 테스트 버전은 시작 방 = 무기방, 가장 먼 막다른 방 = 보스방, 나머지 = 묘지 방이에요.
  /// (보물방·상점방·함정 방·안개 방은 다음 버전에서 이 자리를 나눠 가져요.)
  static FloorMap generate({
    required int seed,
    int floor = 1,
    int rooms = Tuning.floor1Rooms,
    int minBossDistance = 3,
  }) {
    FloorMap? fallback;
    for (var attempt = 0; attempt < 100; attempt++) {
      final rng = Random(seed * 7919 + attempt);
      final map = _tryBuild(rng, seed, floor, rooms);
      if (map == null) continue;
      final bossDist = map.distancesFromStart()[map.boss.cell]!;
      if (bossDist >= minBossDistance) return map;
      fallback ??= map;
    }
    if (fallback != null) return fallback;
    throw StateError('지도를 만들지 못했어요 (seed $seed)');
  }

  static FloorMap? _tryBuild(Random rng, int seed, int floor, int count) {
    final start = FloorMap.startCell;
    final rooms = <Cell, RoomNode>{
      start: RoomNode(start, floor == 1 ? RoomType.weapon : RoomType.graveyard),
    };
    final order = <Cell>[start];
    var guard = 0;
    while (rooms.length < count + 1 && guard++ < 2000) {
      final from = order[rng.nextInt(order.length)];
      final d = Dir.values[rng.nextInt(4)];
      final to = from.step(d);
      if (to.x < 0 || to.y < 0 || to.x >= FloorMap.gridSize || to.y >= FloorMap.gridSize) {
        continue;
      }
      if (rooms.containsKey(to)) continue; // 이미 방이 있으면 건너뛰어요
      rooms[to] = RoomNode(to, RoomType.graveyard);
      rooms[from]!.doors.add(d);
      rooms[to]!.doors.add(d.opposite);
      order.add(to);
    }
    if (rooms.length < count + 1) return null;

    final map = FloorMap(floor: floor, seed: seed, rooms: rooms);
    final dist = map.distancesFromStart();
    // 막다른 방(문이 하나뿐인 방) 중 시작 방에서 가장 먼 곳 = 보스방
    final deadEnds = rooms.values
        .where((r) => r.cell != start && r.doors.length == 1)
        .toList()
      ..sort((a, b) {
        final c = dist[b.cell]!.compareTo(dist[a.cell]!);
        if (c != 0) return c;
        final cy = a.cell.y.compareTo(b.cell.y);
        return cy != 0 ? cy : a.cell.x.compareTo(b.cell.x);
      });
    if (deadEnds.isEmpty) return null;
    deadEnds.first.type = RoomType.boss;
    if (!map.isFullyConnected) return null;
    return map;
  }
}
