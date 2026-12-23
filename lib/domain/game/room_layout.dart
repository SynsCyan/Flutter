// domain 계층: 방 하나의 모양(타일 배치)
//
// 방 크기(칸, 가로×세로): 보스방만 38×11(화면 두 장 너비, 카메라가 옆으로 따라가요),
// 나머지 방은 모두 19×11로 화면 한 장에 꼭 맞아요(맵 구조 결정 12/19).
// 예전 크기(작은 방 11×7, 묘지 방 15×9, 함정 방 25×9, 보스방 19×13)는 이제 안 써요.
// 테두리는 벽이고, 옆방으로 이어지는 쪽 벽 한가운데에 문이 있어요.
// 묘지 방은 손으로 그린 배치 틀 4개 중 하나를 고르고, 좌우로 뒤집어 8가지로 써요.
// 짙은 안개 방도 묘지 방 틀을 그대로 써요(기름만 2배로 닳아요).
import 'floor_map.dart';
import 'geometry.dart';
import 'special_rooms.dart';
import 'tuning.dart';

/// floor·spike·crumble은 걸어 다닐 수 있고, 나머지는 막혀 있어요(문은 열렸을 때만 지나가요).
enum Tile { floor, wall, door, grave, pedestal, spike, crumble, chest, spring, owl }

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
  static Vec centerOf(int x, int y) => Vec((x + 0.5) * tileSize, (y + 0.5) * tileSize);

  Vec get center => Vec(pixelWidth / 2, pixelHeight / 2);

  /// 문으로 들어왔을 때 서는 자리(문 바로 안쪽 칸).
  /// 보스방에서 다음 층으로 내려가는 계단 문 자리(위쪽 벽, 12/21 시안님 결정).
  /// 규칙(12/21 시안님): 위쪽 문 자리(가운데)를 기준으로 오른쪽에 2칸쯤 띄워서 둬요.
  /// 위쪽 문이 실제로 있든 없든 늘 같은 자리예요. 문 그림 폭이 약 1.6칸이라
  /// 가운데끼리 4칸 떨어지면 두 문 사이가 약 2.4칸 비어요.
  static const int stairsDoorOffset = 4;
  ({int x, int y}) get stairsDoorTile => (x: width ~/ 2 + stairsDoorOffset, y: 0);

  Vec entryPoint(Dir fromDoor) {
    final t = doorTiles[fromDoor]!;
    return centerOf(t.x - fromDoor.dx, t.y - fromDoor.dy);
  }

  /// 들어온 자리([entry])에서 [minTiles]칸 안에 있는 몹 자리는 멀리 옮겨요.
  /// (첫 테스트 후기 12/19: 문으로 들어가자마자 몹이 붙어 있었어요.)
  /// 옮길 때는 원래 자리에서 가장 가까운, 문에서 충분히 먼 빈 바닥 칸을 골라요.
  List<EnemySpawn> spawnsAwayFrom(Vec entry, {double minTiles = Tuning.spawnSafeTiles}) {
    final minPx = minTiles * tileSize;
    final used = <int>{};
    final result = <EnemySpawn>[];
    bool farEnough(int x, int y) => centerOf(x, y).distanceTo(entry) >= minPx;
    for (final s in spawns) {
      if (farEnough(s.x, s.y) && used.add(s.y * width + s.x)) {
        result.add(s);
        continue;
      }
      ({int x, int y})? best;
      var bestD = double.infinity;
      for (var y = 1; y < height - 1; y++) {
        for (var x = 1; x < width - 1; x++) {
          if (tiles[y][x] != Tile.floor || !farEnough(x, y)) continue;
          if (used.contains(y * width + x)) continue;
          final d = centerOf(x, y).distanceTo(centerOf(s.x, s.y));
          if (d < bestD) {
            bestD = d;
            best = (x: x, y: y);
          }
        }
      }
      if (best == null) {
        result.add(s);
      } else {
        used.add(best.y * width + best.x);
        result.add(EnemySpawn(s.kind, best.x, best.y));
      }
    }
    return result;
  }

  /// 모든 방은 화면 한 장(320×180)에 딱 맞는 19×11칸이에요.
  /// 19×16 = 304, 11×16 = 176픽셀이라 남는 가장자리(좌우 8, 위아래 2픽셀)는 벽으로 칠해요.
  /// 그래서 방 안에서 화면이 움직이지 않아요(아이작처럼 방 하나 = 화면 하나).
  static const int roomWidth = 19;
  static const int roomHeight = 11;

  static const int bossRoomWidth = 38;

  static ({int w, int h}) sizeFor(RoomType type) =>
      (w: type == RoomType.boss ? bossRoomWidth : roomWidth, h: roomHeight);

  /// 묘지 방 배치 틀. G = 무덤(막힘), r = 그을음 쥐, b = 촛농 덩어리.
  /// 가운데 가로줄(y=5)과 세로줄(x=9)은 비워 둬서 어느 문으로 들어와도 길이 막히지 않아요.
  static const List<List<String>> graveyardTemplates = [
    [
      '###################',
      '#.................#',
      '#.GG..r.....r..GG.#',
      '#.G.............G.#',
      '#.................#',
      '#.......b.........#',
      '#.................#',
      '#.G.............G.#',
      '#.GG..r.....r..GG.#',
      '#.................#',
      '###################',
    ],
    [
      '###################',
      '#.................#',
      '#...G.....r...G...#',
      '#..G...........G..#',
      '#.G.............G.#',
      '#....r...b...r....#',
      '#.G.............G.#',
      '#..G...........G..#',
      '#...G.........G...#',
      '#.................#',
      '###################',
    ],
    [
      '###################',
      '#.................#',
      '#.GGG.....r.......#',
      '#.........b..GGG..#',
      '#..r..............#',
      '#.................#',
      '#.......r....GG...#',
      '#.GGG.............#',
      '#.................#',
      '#.................#',
      '###################',
    ],
    [
      '###################',
      '#.................#',
      '#.G...G.....G...G.#',
      '#........r........#',
      '#..r...........r..#',
      '#........b........#',
      '#.................#',
      '#.G...G.....G...G.#',
      '#.................#',
      '#.................#',
      '###################',
    ],
  ];

  /// 함정 방 틀(19×11). ^ = 가시(오르내림), c = 무너지는 바닥, r = 그을음 쥐.
  /// 가시 2줄 → 무너지는 바닥 2줄 → (쉼) → 무너지는 바닥 2줄 → 가시 2줄, 사이사이 한 줄은 쉬는 자리예요.
  /// 가운데 세로줄(x=9)은 위·아래 문으로 들어올 때 서는 자리라 비워 둬요.
  /// 보상(기름 샘 또는 보상 상자)은 들어온 쪽의 반대편 끝 위쪽(x=2 또는 16, y=2)에 놓여요.
  static const List<String> trapTemplate = [
    '###################',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '#...^^.cc.cc.^^...#',
    '###################',
  ];

  /// 함정 방 쥐 자리(기본값: 적은 적게, 2마리).
  static const List<({int x, int y})> trapRats = [(x: 6, y: 3), (x: 12, y: 7)];

  /// 함정 방 보상 자리.
  static ({int x, int y}) trapLootTile(int side) => (x: side < 0 ? 2 : roomWidth - 3, y: 2);

  /// 보물 상자·올빼미·무기 받침대 자리(방 가운데 위쪽).
  static ({int x, int y}) smallRoomFeatureTile() => (x: roomWidth ~/ 2, y: roomHeight ~/ 2 - 1);

  /// 보스방 틀(38×11). 화면 두 장 너비라 쥐 왕을 피해 옆으로 달릴 자리가 넉넉해요.
  static const List<String> bossTemplate = [
    '######################################',
    '#....................................#',
    '#.GG..............................GG.#',
    '#.G........G..............G.......G..#',
    '#....................................#',
    '#....................................#',
    '#....................................#',
    '#.G........G..............G.......G..#',
    '#.GG..............................GG.#',
    '#....................................#',
    '######################################',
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
    } else if (room.type == RoomType.trap) {
      template = trapTemplate;
    }

    final tiles = List.generate(
        h,
        (y) => List.generate(w, (x) {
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
            case '^':
              tiles[y][x] = Tile.spike;
            case 'c':
              tiles[y][x] = Tile.crumble;
          }
        }
      }
    }
    final feature = smallRoomFeatureTile();
    switch (room.type) {
      case RoomType.weapon:
        tiles[feature.y][feature.x] = Tile.pedestal; // 무기 받침대
      case RoomType.treasure:
        tiles[feature.y][feature.x] = Tile.chest; // 보물 상자
      case RoomType.owlShop:
        tiles[feature.y][feature.x] = Tile.owl; // 올빼미 상인
      case RoomType.trap:
        for (final r in trapRats) {
          spawns.add(EnemySpawn(SpawnKind.rat, r.x, r.y));
        }
        if (room.lootSide != 0 && room.trapLoot != null) {
          final t = trapLootTile(room.lootSide);
          tiles[t.y][t.x] = room.trapLoot == TrapLoot.oilSpring ? Tile.spring : Tile.chest;
        }
      default:
        break;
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
