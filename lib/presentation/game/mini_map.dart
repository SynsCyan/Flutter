// presentation 계층: 오른쪽 위 작은 층 지도(미니맵)
//
// 가 본 방만 보여요. 등불 기름이 70 이상이면 지금 방의 옆방 종류까지 미리 보여요.
// 특수방은 아이콘으로 보여요(맵 구조 결정 12/19): 보물방 상자, 상점 올빼미, 보스방 해골, 함정 가시, 짙은 안개 구름.
// 1층 무기방은 지도 밖 시작 화면이라 미니맵에 안 나와요.
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../domain/game/floor_map.dart';
import '../../domain/game/geometry.dart';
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
    if (peek && run.onMap) {
      for (final d in run.room.doors) {
        shown.add(run.room.cell.step(d));
      }
    }
    final link = Paint()..color = const Color(0x88A0A8C0)..strokeWidth = 1.5;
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
      if (r.visited || peek) _icon(canvas, r.type, rect.deflate(cell * 0.08));
    }
  }

  /// 특수방 아이콘. 칸이 작아서 도형 몇 개로 그려요.
  void _icon(Canvas canvas, RoomType type, Rect b) {
    final w = b.width, h = b.height;
    final c = b.center;
    Paint fill(Color color) => Paint()..color = color;
    switch (type) {
      case RoomType.treasure: // 상자
        canvas.drawRect(Rect.fromLTWH(b.left + w * 0.12, b.top + h * 0.35, w * 0.76, h * 0.5), fill(WickColors.mapTreasure));
        canvas.drawRect(Rect.fromLTWH(b.left + w * 0.12, b.top + h * 0.35, w * 0.76, h * 0.12), fill(const Color(0xFF7A4E12)));
        canvas.drawRect(Rect.fromCenter(center: c + Offset(0, h * 0.1), width: w * 0.14, height: h * 0.16), fill(const Color(0xFF7A4E12)));
      case RoomType.owlShop: // 올빼미 얼굴
        canvas.drawOval(Rect.fromCenter(center: c, width: w * 0.8, height: h * 0.8), fill(WickColors.mapShop));
        for (final dx in [-0.18, 0.18]) {
          canvas.drawCircle(c + Offset(w * dx, -h * 0.05), w * 0.12, fill(const Color(0xFFF2EAD3)));
          canvas.drawCircle(c + Offset(w * dx, -h * 0.05), w * 0.05, fill(const Color(0xFF1A1A1A)));
        }
      case RoomType.boss: // 해골
        canvas.drawCircle(c - Offset(0, h * 0.06), w * 0.36, fill(const Color(0xFFEDE6D6)));
        canvas.drawRect(Rect.fromCenter(center: c + Offset(0, h * 0.28), width: w * 0.4, height: h * 0.18), fill(const Color(0xFFEDE6D6)));
        for (final dx in [-0.15, 0.15]) {
          canvas.drawCircle(c + Offset(w * dx, -h * 0.06), w * 0.09, fill(WickColors.danger));
        }
      case RoomType.trap: // 가시
        final path = Path();
        for (var i = 0; i < 3; i++) {
          final x0 = b.left + w * (0.08 + i * 0.28);
          path
            ..moveTo(x0, b.bottom - h * 0.12)
            ..lineTo(x0 + w * 0.14, b.top + h * 0.15)
            ..lineTo(x0 + w * 0.28, b.bottom - h * 0.12)
            ..close();
        }
        canvas.drawPath(path, fill(WickColors.mapTrap));
      case RoomType.fog: // 구름
        final p = fill(WickColors.mapFog);
        canvas.drawCircle(c + Offset(-w * 0.18, h * 0.08), w * 0.2, p);
        canvas.drawCircle(c + Offset(w * 0.04, -h * 0.06), w * 0.26, p);
        canvas.drawCircle(c + Offset(w * 0.24, h * 0.1), w * 0.18, p);
        canvas.drawRect(Rect.fromLTWH(b.left + w * 0.1, c.dy + h * 0.05, w * 0.8, h * 0.22), p);
      default:
        break;
    }
  }

  Offset _center(Cell c) => Offset((c.x + 0.5) * cell, (c.y + 0.5) * cell);

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
