// presentation 계층: 오른쪽 위 작은 층 지도(미니맵)
//
// 지금 있는 방을 늘 가운데에 두고, 방을 옮기면 지도가 부드럽게 따라 움직여요(12/21 시안님 요청).
// 1층 무기방은 지도 밖 시작 화면이라 미니맵에 안 나와요(맵 구조 결정 12/19).
// 틀 밖으로 나가는 방은 잘라서 안 보여요.
// 가 본 방과, 정리한 방의 옆방 자리를 보여요. 등불 기름이 70 이상이면 지금 방의 옆방 종류까지 미리 보여요.
// 방 안의 작은 네모 색: 빨강 보스방, 노랑 보물방, 청록 올빼미 상점방, 주황 함정 방, 보라 안개 방.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../domain/game/floor_map.dart';
import '../../domain/game/geometry.dart';
import '../../infrastructure/game/wick_sprites.dart';
import 'palette.dart';

class MiniMap extends StatefulWidget {
  final FloorRun run;
  final double cell;
  const MiniMap({super.key, required this.run, this.cell = 9});

  @override
  State<MiniMap> createState() => _MiniMapState();
}

class _MiniMapState extends State<MiniMap> {
  /// 지도 가운데에 오는 칸 위치(칸 단위). 지금 방 쪽으로 조금씩 따라가요.
  Offset? _focus;
  final Stopwatch _clock = Stopwatch()..start();

  // 1층 무기방은 지도 밖이라(맵 구조 결정 12/19) 그동안은 바둑판 한가운데(빈 시작 방 자리)를 보여 줘요.
  Offset _target() {
    final c = widget.run.onMap ? widget.run.room.cell : FloorMap.startCell;
    return Offset(c.x + 0.5, c.y + 0.5);
  }

  @override
  Widget build(BuildContext context) {
    final target = _target();
    final dt = _clock.elapsedMicroseconds / 1e6;
    _clock.reset();
    final f = _focus;
    if (f == null || (f - target).distance > FloorMap.gridSize) {
      _focus = target;
    } else {
      // 약 0.15초 안에 거의 다 따라가요.
      final k = 1 - math.exp(-dt * 20);
      final next = Offset.lerp(f, target, k)!;
      _focus = (next - target).distance < 0.01 ? target : next;
    }
    final s = FloorMap.gridSize * widget.cell;
    return SizedBox(
      width: s,
      height: s,
      child: ClipRect(child: CustomPaint(painter: _MiniMapPainter(widget.run, widget.cell, _focus!))),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  final FloorRun run;
  final double cell;
  final Offset focus;
  _MiniMapPainter(this.run, this.cell, this.focus);

  @override
  void paint(Canvas canvas, Size size) {
    final peek = run.lantern.oil >= 70;
    final shown = <Cell>{};
    for (final r in run.map.rooms.values) {
      if (r.visited) shown.add(r.cell);
      // 정리한 방은 문으로 이어진 옆방 자리까지 보여 줘요(12/21 시안님 요청). 방 종류는 안 보여요.
      if (r.visited && r.cleared) {
        for (final d in r.doors) {
          shown.add(r.cell.step(d));
        }
      }
    }
    if (peek && run.onMap) {
      for (final d in run.room.doors) {
        shown.add(run.room.cell.step(d));
      }
    }
    final link = Paint()
      ..color = const Color(0x88A0A8C0)
      ..strokeWidth = 1.5;
    for (final c in shown) {
      final r = run.map.rooms[c]!;
      for (final d in r.doors) {
        if (d == Dir.right || d == Dir.down) {
          final n = c.step(d);
          if (shown.contains(n)) {
            canvas.drawLine(_center(c), _center(n), link);
          }
        }
      }
    }
    for (final c in shown) {
      final r = run.map.rooms[c]!;
      final rect = Rect.fromCenter(center: _center(c), width: cell * 0.7, height: cell * 0.7);
      Color color;
      if (r == run.room) {
        color = WickColors.retriever;
      } else if (!r.visited) {
        color = const Color(0x66A0A8C0);
      } else {
        color = r.cleared ? const Color(0xFF7D86A3) : const Color(0xFF4B556E);
      }
      canvas.drawRect(rect, Paint()..color = color);
      final mark = switch (r.type) {
        RoomType.boss => WickColors.danger,
        RoomType.treasure => WickColors.mapTreasure,
        RoomType.owlShop => WickColors.mapShop,
        RoomType.trap => WickColors.mapTrap,
        RoomType.fog => WickColors.mapFog,
        _ => null,
      };
      if (mark != null && (r.visited || peek)) {
        // 특수방은 잼민이 미니맵 아이콘(12/20)으로 보여 줘요. 그림이 없으면 색 네모.
        final icon = WickSprites.current?['mm_${r.type.name}'];
        if (icon != null) {
          final s = cell * 0.95;
          final w = icon.width * s / math.max(icon.width, icon.height);
          final h = icon.height * s / math.max(icon.width, icon.height);
          canvas.drawImageRect(icon, Rect.fromLTWH(0, 0, icon.width.toDouble(), icon.height.toDouble()),
              Rect.fromCenter(center: rect.center, width: w, height: h), Paint()..filterQuality = FilterQuality.none);
        } else {
          canvas.drawRect(rect.deflate(cell * 0.18), Paint()..color = mark);
        }
      }
      if (r == run.room && mark != null) {
        // 특수방 아이콘에 가려도 지금 있는 방인 걸 알 수 있게 테두리를 둘러요.
        canvas.drawRect(
            rect.inflate(cell * 0.12),
            Paint()
              ..color = WickColors.retriever
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);
      }
    }
  }

  Offset _center(Cell c) => Offset((c.x + 0.5 - focus.dx) * cell + _half, (c.y + 0.5 - focus.dy) * cell + _half);

  double get _half => FloorMap.gridSize * cell / 2;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
