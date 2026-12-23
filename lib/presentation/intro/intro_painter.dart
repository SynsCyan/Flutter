// presentation 계층: 인트로 그리기
//
// 잼민이 최종 인트로(wick_intro_최종_사운드포함.html, 12/20 밤)의 render()를 옮겼어요. 그림 좌표는 1280x720이에요.
// 1) 글자 지운 배경 + 들고 있는 등불이 숨 쉬듯 빛나요(막이 걷히기 시작하면)
//    그 위에 320x180 제목 판(intro_title_layer.dart)을 4배로 늘려 덮어요(문 쪽으로 다가가도 판은 그대로)
// 2) 시작하면: 철문 두 짝(배경에서 잘라 낸 진짜 그림)이 안쪽으로 열리고 문 너머는 깜깜해요.
//    화면이 문 쪽으로 다가가며 둘레가 어두워져요(12/22 잼민이 문 수정판).
// 3) 마지막에 바둑판 무늬로 검게 덮여요
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'intro_glyphs.dart';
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
  IntroPainter(
      {required this.t,
      required this.progress,
      required this.image,
      this.layer,
      this.lanternOn = true,
      this.gateLeft,
      this.gateRight});

  /// 화면이 열린 뒤 흐른 시간(빛이 숨 쉬는 데 써요)
  final double t;

  /// 시작을 누른 뒤 흐른 시간. 아직 안 눌렀으면 0이에요.
  final double progress;
  final ui.Image? image;

  /// 320x180 제목 판(막·제목·버튼). 아직 없으면 null
  final ui.Image? layer;

  /// 등불 빛(막이 걷히기 시작한 뒤부터 켜요)
  final bool lanternOn;

  /// 철문 왼쪽·오른쪽 짝. 없으면 문 자리가 검게만 열려요.
  final ui.Image? gateLeft;
  final ui.Image? gateRight;

  static final Paint _pix = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  // 철문 아치 자리(1280x720 기준)
  static const double _left = 755, _right = 937, _mid = 845, _springY = 262, _peakY = 170, _botY = 499;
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
    if (lanternOn) _glows(canvas);
    if (open > 0) _gate(canvas, open);
    canvas.restore();
    final lay = layer;
    if (lay != null) {
      canvas.drawImageRect(lay, Rect.fromLTWH(0, 0, lay.width.toDouble(), lay.height.toDouble()),
          const Rect.fromLTWH(0, 0, artW, artH), _pix);
    }

    final d = IntroTimeline.dither(progress);
    if (d > 0) _dither(canvas, d);
    canvas.restore();
  }

  /// 들고 있는 등불 유리(잼민이가 잰 자리)에서 퍼지는 부드러운 빛
  void _glows(Canvas c) {
    final f = 0.5 + 0.5 * math.sin(t * 4.8) * 0.65 + math.cos(t * 11.2) * 0.15;
    final at = Offset(introLantern['retriever']!.$1, introLantern['retriever']!.$2);
    final r = 52 + f * 8, a = 0.20 + f * 0.12;
    c.drawCircle(
        at,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            Color.fromRGBO(255, 200, 90, a),
            Color.fromRGBO(255, 180, 70, a * 0.4),
            const Color.fromRGBO(255, 170, 60, 0),
          ], stops: const [
            0,
            0.45,
            1
          ]).createShader(Rect.fromCircle(center: at, radius: r)));
  }

  /// 철문 두 짝이 바깥 경첩을 축으로 안쪽(깜깜한 지하)으로 열려요. 빛은 새지 않아요.
  void _gate(Canvas c, double open) {
    const rx = (_right - _left) / 2;
    const ry = _springY - _peakY;
    const gateH = _botY - _peakY;
    final ease = open < 0.5 ? 2 * open * open : 1 - math.pow(-2 * open + 2, 2) / 2;
    final angle = ease * 1.26; // 최대 약 72도
    final cosA = math.max(0.08, math.cos(angle));
    final sinA = math.sin(angle);
    const voidColor = Color(0xFF05040A);

    final arch = Path()
      ..moveTo(_left, _botY)
      ..lineTo(_left, _springY)
      ..arcTo(
          Rect.fromCenter(center: const Offset(_mid, _springY), width: rx * 2, height: ry * 2), math.pi, math.pi, false)
      ..lineTo(_right, _botY)
      ..close();
    c.save();
    c.clipPath(arch);
    c.drawRect(const Rect.fromLTRB(_left, _peakY, _right, _botY), Paint()..color = voidColor);

    final left = gateLeft, right = gateRight;
    if (left != null && right != null) {
      const step = 2.0; // 2픽셀 띠로 잘라 그려서 도트 느낌을 살려요
      final maxDark = 0.72 * ease;
      final persp = 0.14 * sinA;
      void strip(ui.Image leaf, double sx, double w, double dx, double depth) {
        final dw = math.max(1.0, (w * cosA).ceilToDouble() + 1);
        final dh = (gateH * (1 - depth * persp)).roundToDouble();
        final dy = (_peakY + (gateH - dh) * 0.52).roundToDouble();
        final dst = Rect.fromLTWH(dx, dy, dw, dh);
        c.drawImageRect(leaf, Rect.fromLTWH(sx, 0, w, gateH), dst, _pix);
        final dark = depth * maxDark;
        if (dark > 0.02) c.drawRect(dst, Paint()..color = voidColor.withValues(alpha: dark));
      }

      final lw = left.width.toDouble();
      for (var sx = 0.0; sx < lw; sx += step) {
        final w = math.min(step, lw - sx);
        strip(left, sx, w, (_left + sx * cosA).roundToDouble(), sx / lw);
      }
      final rw = right.width.toDouble();
      for (var sx = 0.0; sx < rw; sx += step) {
        final w = math.min(step, rw - sx);
        strip(right, sx, w, (_right - (rw - sx) * cosA).roundToDouble(), (rw - sx) / rw);
      }
    }

    // 아치 안쪽 둘레를 어둡게
    c.drawRect(
        const Rect.fromLTRB(_left, _peakY, _right, _botY),
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(_mid, _peakY + gateH * 0.48),
            math.max(rx, gateH) * 0.85,
            [
              voidColor.withValues(alpha: 0.18 * ease),
              voidColor.withValues(alpha: 0.45 + 0.25 * ease),
              voidColor.withValues(alpha: 0.92),
            ],
            const [0, 0.65, 1],
            TileMode.clamp,
            null,
            const Offset(_mid, _peakY + gateH * 0.45),
            math.min(rx, gateH) * 0.15,
          ));
    c.restore();

    // 문 안으로 들어가며 화면 전체가 살짝 어두워져요
    c.drawRect(
        const Rect.fromLTWH(0, 0, artW, artH),
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(artW / 2, artH / 2),
            artW * 0.72,
            [
              voidColor.withValues(alpha: 0.10 + 0.22 * ease),
              voidColor.withValues(alpha: 0.28 + 0.48 * ease),
            ],
            const [0, 1],
            TileMode.clamp,
            null,
            const Offset(_mid, _peakY + gateH * 0.48),
            80 * (1 - ease * 0.35),
          ));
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
  bool shouldRepaint(IntroPainter old) =>
      old.t != t ||
      old.progress != progress ||
      old.image != image ||
      old.layer != layer ||
      old.gateLeft != gateLeft;
}
