// domain 계층: 방 하나의 모양(타일 배치)
//
// 방 크기(칸, 가로×세로): 작은 방 11×7(무기방), 기본 방 15×9(묘지 방), 큰 방 19×13(보스방).
// 테두리는 벽이고, 옆방으로 이어지는 쪽 벽 한가운데에 문이 있어요.
// 묘지 방은 손으로 그린 배치 틀 4개 중 하나를 고르고, 좌우로 뒤집어 8가지로 써요.
import 'floor_map.dart';
import 'geometry.dart';
import 'tuning.dart';

enum Tile { floor, wall, door, grave, pedestal }

enum SpawnKind { rat, blob }

class EnemySpawn {
  final SpawnKind kind;
  final int x;
  final int y;
  const EnemySpawn(this.kind, this.x, this.y);
}

class RoomLayout {
  final int width; // 칸
  final int height;
  final List<List<Tile>> tiles; // tiles[y][x]
  final List<EnemySpawn> spawns;
  final Map<Dir, ({int x, int y})> doorTiles;

  RoomLayout._(this.width, this.height, this.tiles, this.spawns, this.doorTiles);

  double get pixelWidth => width * tileSize;
  double get pixelHeight => height * tileSize;

  Tile tileAt(int x, int y) {
    if (x < 0 || y < 0 || x >= width || y >= height) return Tile.wall;
    return tiles[y][x];
  }

  /// 칸 한가운데의 픽셀 위치.
  static Vec centerOf(int x, int y) =>
      Vec((x + 0.5) * tileSize, (y + 0.5) * tileSize);

  Vec get center => Vec(pixelWidth / 2, pixelHeight / 2);

  /// 문으로 들어왔을 때 서는 자리(문 바로 안쪽 칸).
  Vec entryPoint(Dir fromDoor) {
    final t = doorTiles[fromDoor]!;
    return centerOf(t.x - fromDoor.dx, t.y - fromDoor.dy);
  }

  static ({int w, int h}) sizeFor(RoomType type) => switch (type) {
        RoomType.weapon || RoomType.treasure || RoomType.owlShop => (w: 11, h: 7),
        RoomType.boss => (w: 19, h: 13),
        RoomType.trap => (w: 25, h: 9),
        _ => (w: 15, h: 9),
      };

  /// 묘지 방 배치 틀. G = 무덤(막힘), r = 그을음 쥐, b = 촛농 덩어리.
  /// 가운데 가로줄과 세로줄은 비워 둬서 어느 문으로 들어와도 길이 막히지 않아요.
  static const List<List<String>> graveyardTemplates = [
    [
      '###############',
      '#.............#',
      '#.GG.r...r.GG.#',
      '#.............#',
      '#......b......#',
      '#.............#',
      '#.GG.r...r.GG.#',
      '#.............#',
      '###############',
    ],
    [
      '###############',
      '#.............#',
      '#..G...r...G..#',
      '#.G.........G.#',
      '#...r..b..r...#',
      '#.G.........G.#',
      '#..G.......G..#',
      '#.............#',
      '###############',
    ],
    [
      '###############',
      '#.............#',
      '#.GGG...r.....#',
      '#.....b...GG..#',
      '#.r...........#',
      '#.....r...GG..#',
      '#.GGG.........#',
      '#.............#',
      '###############',
    ],
    [
      '###############',
      '#.............#',
      '#.G..G...G..G.#',
      '#......r......#',
      '#.r.........r.#',
      '#......b......#',
      '#.G..G...G..G.#',
      '#.............#',
      '###############',
    ],
  ];

  static const List<String> bossTemplate = [
    '###################',
    '#.................#',
    '#.GG...........GG.#',
    '#.G.............G.#',
    '#.................#',
    '#.................#',
    '#.................#',
    '#.................#',
    '#.................#',
    '#.G.............G.#',
    '#.GG...........GG.#',
    '#.................#',
    '###################',
  ];

  /// 방 하나의 모양을 만들어요. [variant]로 묘지 방 틀과 뒤집기를 정해요(0~7).
  factory RoomLayout.build(RoomNode room, {int variant = 0}) {
    final size = sizeFor(room.type);
    final w = size.w, h = size.h;
    List<String>? template;
    var mirror = false;
    if (room.type == RoomType.graveyard || room.type == RoomType.fog) {
      final n = graveyardTemplates.length;
      template = graveyardTemplates[variant % n];
      mirror = (variant ~/ n) % 2 == 1;
    } else if (room.type == RoomType.boss) {
      template = bossTemplate;
    }

    final tiles = List.generate(h, (y) => List.generate(w, (x) {
          final edge = x == 0 || y == 0 || x == w - 1 || y == h - 1;
          return edge ? Tile.wall : Tile.floor;
        }));
    final spawns = <EnemySpawn>[];

    if (template != null) {
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final c = template[y][mirror ? w - 1 - x : x];
          switch (c) {
            case 'G':
              tiles[y][x] = Tile.grave;
            case 'r':
              spawns.add(EnemySpawn(SpawnKind.rat, x, y));
            case 'b':
              spawns.add(EnemySpawn(SpawnKind.blob, x, y));
          }
        }
      }
    }
    if (room.type == RoomType.weapon) {
      tiles[h ~/ 2 - 1][w ~/ 2] = Tile.pedestal; // 무기 받침대
    }

    final doorTiles = <Dir, ({int x, int y})>{};
    for (final d in room.doors) {
      final pos = switch (d) {
        Dir.up => (x: w ~/ 2, y: 0),
        Dir.down => (x: w ~/ 2, y: h - 1),
        Dir.left => (x: 0, y: h ~/ 2),
        Dir.right => (x: w - 1, y: h ~/ 2),
      };
      tiles[pos.y][pos.x] = Tile.door;
      doorTiles[d] = pos;
    }
    return RoomLayout._(w, h, tiles, spawns, doorTiles);
  }
}
