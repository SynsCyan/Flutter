// presentation 계층: 오른쪽 위 작은 층 지도(미니맵)
//
// 가 본 방만 보여요. 등불 기름이 70 이상이면 지금 방의 옆방 종류까지 미리 보여요.
// 방 안의 작은 네모 색: 빨강 보스방, 노랑 보물방, 청록 올빼미 상점방, 주황 함정 방, 보라 안개 방.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../domain/game/floor_map.dart';
import '../../domain/game/geometry.dart';
import '../../infrastructure/game/wick_sprites.dart';
import 'palette.dart';

class MiniMap extends StatelessWidget {
  final FloorRun run;
  final double cell;
  const MiniMap({super.key, required this.run, this.cell = 9});

  @override
  Widget build(BuildContext context) {
    final s = FloorMap.gridSize * cell;
    return SizedBox(width: s, height: s, child: CustomPaint(painter: _MiniMapPainter(run, cell)));
  }
}

class _MiniMapPainter extends CustomPainter {
  final FloorRun run;
  final double cell;
  _MiniMapPainter(this.run, this.cell);

  @override
  void paint(Canvas canvas, Size size) {
    final peek = run.lantern.oil >= 70;
    final shown = <Cell>{};
    for (final r in run.map.rooms.values) {
      if (r.visited) shown.add(r.cell);
    }
    if (peek) {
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
    }
  }

  Offset _center(Cell c) => Offset((c.x + 0.5) * cell, (c.y + 0.5) * cell);

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
