// presentation 계층: 인트로 그리기
//
// 미리 뽑아 둔 인트로 그림(320x180) 한 장을 화면 가운데에 정수배로 키워 그려요.
// 오른쪽 위 EN/KO 버튼만 여기서 직접 그려요(그림에서는 뺐어요).
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'intro_timeline.dart';

const double artW = 320;
const double artH = 180;

/// 화면 크기에 맞춰 도화지(320x180)를 얼마나 키우고 어디에 둘지
class IntroLayout {
  IntroLayout(Size size) {
    final fit = (size.width / artW) < (size.height / artH) ? size.width / artW : size.height / artH;
    // 칸 크기를 정수로 맞추면 도트가 또렷해요.
    scale = fit >= 1 ? fit.floorToDouble() : fit;
    offset = Offset(
      ((size.width - artW * scale) / 2).floorToDouble(),
      ((size.height - artH * scale) / 2).floorToDouble(),
    );
  }

  late final double scale;
  late final Offset offset;

  /// 화면에서 누른 위치를 도화지 칸 좌표로 바꿔요.
  Offset toArt(Offset screen) => (screen - offset) / scale;
}

/// 버튼 위치 (도화지 칸 기준, 잼민이 HTML과 같은 자리)
class TitlePlacement {
  TitlePlacement._();
  static Rect get languageButton => const Rect.fromLTWH(290, 8, 22, 19);
  static Rect get startButton => const Rect.fromLTWH(36, 78, 92, 20);
}

class IntroPainter extends CustomPainter {
  IntroPainter({required this.t, required this.english, required this.frame});

  final double t;
  final bool english;
  final ui.Image? frame;

  static final Paint _pix = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF05050D));
    final l = IntroLayout(size);
    canvas.save();
    canvas.translate(l.offset.dx, l.offset.dy);
    canvas.scale(l.scale);
    final img = frame;
    if (img != null) {
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          const Rect.fromLTWH(0, 0, artW, artH), _pix);
    }
    if (t >= IntroTimeline.done - 1.2) _languageButton(canvas);
    canvas.restore();
  }

  /// 잼민이 HTML의 연보라 도트 버튼 모양을 따라 그려요.
  void _languageButton(Canvas canvas) {
    final a = ((t - (IntroTimeline.done - 1.2)) / 1.2).clamp(0.0, 1.0);
    final r = TitlePlacement.languageButton;
    Paint p(int c) => Paint()..color = Color(c).withValues(alpha: a);
    canvas.drawRect(Rect.fromLTWH(r.left + 1, r.top, r.width - 2, r.height), p(0xFF0F0B1A));
    canvas.drawRect(Rect.fromLTWH(r.left, r.top + 1, r.width, r.height - 2), p(0xFF0F0B1A));
    canvas.drawRect(Rect.fromLTWH(r.left + 1, r.top + 1, r.width - 2, r.height - 2), p(0xFF5B4A7A));
    canvas.drawRect(Rect.fromLTWH(r.left + 2, r.top + 2, r.width - 4, r.height - 4), p(0xFF1F1830));
    final tp = TextPainter(
      text: TextSpan(
          text: english ? 'EN' : 'KO',
          style: TextStyle(fontFamily: 'Roboto', fontSize: 7, color: const Color(0xFFD6CCEB).withValues(alpha: a))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(IntroPainter old) => old.t != t || old.english != english || old.frame != frame;
}
