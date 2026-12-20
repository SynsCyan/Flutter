// presentation 계층: 인트로 그리기
//
// 잼민이 새 인트로(wick_intro_원본기반.html)의 render()를 옮겼어요. 그림 좌표는 1280x720이에요.
// 1) 타이틀 그림 + 위쪽 촛불·들고 있는 등불이 숨 쉬듯 빛나요
// 2) 시작하면: 철문 안에 빛이 새고 쇠창살이 갈라지며, 화면이 문 쪽으로 다가가요
// 3) 마지막에 바둑판 무늬로 검게 덮여요
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'intro_timeline.dart';

const double artW = 1280;
const double artH = 720;

/// 화면 크기에 맞춰 그림(1280x720)을 얼마나 줄이고 어디에 둘지(가운데, 비율 유지)
class IntroLayout {
  IntroLayout(Size size) {
    scale = math.min(size.width / artW, size.height / artH);
    offset = Offset((size.width - artW * scale) / 2, (size.height - artH * scale) / 2);
  }

  late final double scale;
  late final Offset offset;

  /// 화면에서 누른 위치를 그림 좌표로 바꿔요.
  Offset toArt(Offset screen) => (screen - offset) / scale;
}

class IntroPainter extends CustomPainter {
  IntroPainter({required this.t, required this.progress, required this.image});

  /// 화면이 열린 뒤 흐른 시간(빛이 숨 쉬는 데 써요)
  final double t;

  /// 시작을 누른 뒤 흐른 시간. 아직 안 눌렀으면 0이에요.
  final double progress;
  final ui.Image? image;

  static final Paint _pix = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  // 철문 아치 자리(1280x720 기준)
  static const double _left = 750, _right = 930, _mid = 840, _springY = 262, _peakY = 170, _botY = 452;
  static const _bayer = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF05050D));
    final l = IntroLayout(size);
    canvas.save();
    canvas.translate(l.offset.dx, l.offset.dy);
    canvas.scale(l.scale);
    canvas.clipRect(const Rect.fromLTWH(0, 0, artW, artH));

    final open = IntroTimeline.open(progress);
    final zoom = IntroTimeline.zoom(progress);
    canvas.save();
    final cam = 1 + zoom * zoom * 0.75;
    canvas.translate(_mid, 330);
    canvas.scale(cam);
    canvas.translate(-_mid, -330);
    final img = image;
    if (img != null) {
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          const Rect.fromLTWH(0, 0, artW, artH), _pix);
    }
    _glows(canvas);
    if (open > 0) _gateLight(canvas, open);
    canvas.restore();

    final d = IntroTimeline.dither(progress);
    if (d > 0) _dither(canvas, d);
    canvas.restore();
  }

  void _glows(Canvas c) {
    final plus = Paint()..blendMode = BlendMode.plus;
    final f = 0.5 + 0.5 * math.sin(t * 7.5);
    c.drawCircle(const Offset(346, 102), 26 + f * 6, plus..color = Color.fromRGBO(255, 210, 100, 0.14 + f * 0.12));
    final lp = 0.5 + 0.5 * math.sin(t * 3.8);
    c.drawCircle(const Offset(431, 538), 42 + lp * 10, plus..color = Color.fromRGBO(255, 199, 90, 0.10 + lp * 0.08));
  }

  void _gateLight(Canvas c, double open) {
    const rx = (_right - _left) / 2;
    const ry = _springY - _peakY;
    final arch = Path()
      ..moveTo(_left, _botY)
      ..lineTo(_left, _springY)
      ..arcTo(
          Rect.fromCenter(center: const Offset(_mid, _springY), width: rx * 2, height: ry * 2), math.pi, math.pi, false)
      ..lineTo(_right, _botY)
      ..close();
    c.save();
    c.clipPath(arch);
    final reveal = math.min(1.0, open * 1.15);
    c.drawRect(const Rect.fromLTRB(_left, _peakY, _right, _botY),
        Paint()..color = Color.fromRGBO(5, 5, 13, 0.4 + reveal * 0.45));
    final gap = rx * 1.9 * reveal;
    c.drawRect(Rect.fromLTWH(_mid - gap / 2, _peakY + 18, gap, _botY - _peakY),
        Paint()..color = Color.fromRGBO(255, 200, 95, reveal * 0.55));
    c.drawRect(Rect.fromLTWH(_mid - gap * 0.34, _peakY + 34, gap * 0.68, _botY - _peakY),
        Paint()..color = Color.fromRGBO(255, 246, 210, reveal * 0.85));
    // 갈라지는 쇠창살
    final cosA = math.cos(open * 1.25);
    final bar = Paint()..color = const Color(0xFF1A1C33);
    for (final side in const [-1, 1]) {
      final hinge = side == -1 ? _left : _right;
      for (var i = 0; i < 5; i++) {
        final x = hinge - side * ((i / 4) * (rx - 6) * cosA);
        c.drawRect(Rect.fromLTWH((x - 4).roundToDouble(), _peakY + 14, 8, _botY - _peakY), bar);
      }
    }
    c.restore();
  }

  void _dither(Canvas c, double p) {
    const cell = 16.0;
    final black = Paint()..color = const Color(0xFF05050D);
    for (var r = 0; r * cell < artH; r++) {
      for (var col = 0; col * cell < artW; col++) {
        if (p >= (_bayer[r & 3][col & 3] + 0.5) / 16) {
          c.drawRect(Rect.fromLTWH(col * cell, r * cell, cell, cell), black);
        }
      }
    }
  }

  @override
  bool shouldRepaint(IntroPainter old) => old.t != t || old.progress != progress || old.image != image;
}
