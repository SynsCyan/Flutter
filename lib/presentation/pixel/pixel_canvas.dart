// presentation 계층: 도트(픽셀) 그림을 그리는 도구
//
// 화면을 192 x 108 칸짜리 "작은 도화지"로 보고, 칸 하나를 색칠하는 방식으로
// 그림을 그려요. 나중에 이 도화지를 화면 크기에 맞게 크게 늘리면 도트 느낌이 나요.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class PixelCanvas {
  PixelCanvas(this.canvas);

  final Canvas canvas;
  final Paint _paint = Paint()..isAntiAlias = false;

  /// 칸 하나 색칠하기
  void px(int x, int y, Color color) {
    _paint.color = color;
    canvas.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), _paint);
  }

  /// 네모 칠하기 (x, y에서 시작해 가로 w, 세로 h 칸)
  void rect(int x, int y, int w, int h, Color color) {
    if (w <= 0 || h <= 0) return;
    _paint.color = color;
    canvas.drawRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      _paint,
    );
  }

  /// 두 점을 잇는 선 (브레젠험 알고리즘: 도트로 선을 긋는 고전적인 방법)
  void line(int x0, int y0, int x1, int y1, Color color) {
    var dx = (x1 - x0).abs();
    var dy = -(y1 - y0).abs();
    final sx = x0 < x1 ? 1 : -1;
    final sy = y0 < y1 ? 1 : -1;
    var err = dx + dy;
    var x = x0;
    var y = y0;
    while (true) {
      px(x, y, color);
      if (x == x1 && y == y1) break;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        x += sx;
      }
      if (e2 <= dx) {
        err += dx;
        y += sy;
      }
    }
  }

  /// 꽉 찬 원
  void disc(int cx, int cy, int r, Color color) {
    for (var dy = -r; dy <= r; dy++) {
      final half = math.sqrt(r * r - dy * dy + 0.5).floor();
      rect(cx - half, cy + dy, half * 2 + 1, 1, color);
    }
  }

  /// 빛을 "더하는" 방식으로 칸 하나를 밝게 해요. (어두운 곳이 따뜻하게 밝아져요)
  void glowPx(int x, int y, Color color) {
    _glowPaint.color = color;
    canvas.drawRect(
        Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), _glowPaint);
  }

  final Paint _glowPaint = Paint()
    ..isAntiAlias = false
    ..blendMode = BlendMode.plus;

  /// 0과 1로 된 그림(비트맵)을 찍기. '#' 칸만 색칠해요.
  void bitmap(List<String> rows, int x, int y, Color color, {int scale = 1}) {
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        if (row.codeUnitAt(c) == 0x23) {
          rect(x + c * scale, y + r * scale, scale, scale, color);
        }
      }
    }
  }
}

/// 4x4 베이어 디더링 표. 0~1 사이 밝기를 "점을 듬성듬성 찍는" 방식으로
/// 표현할 때 써요. 옛날 게임기처럼 보이게 하는 기법이에요.
const List<int> _bayer4 = [
  0,
  8,
  2,
  10,
  12,
  4,
  14,
  6,
  3,
  11,
  1,
  9,
  15,
  7,
  13,
  5
];

/// (x, y) 칸에 밝기 [amount](0~1)를 줄 때 이 칸을 칠할지 말지 알려줘요.
bool ditherOn(int x, int y, double amount) {
  if (amount <= 0) return false;
  if (amount >= 1) return true;
  final t = _bayer4[(y & 3) * 4 + (x & 3)];
  return amount * 16 > t + 0.5;
}

/// 같은 입력에는 늘 같은 값을 주는 간단한 난수 (별 위치 등을 고정하려고 씀)
double hashRandom(int n) {
  var h = n * 374761393 + 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 0xFFFF;
}
