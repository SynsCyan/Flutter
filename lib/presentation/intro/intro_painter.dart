// presentation 계층: 인트로 한 장면(한 프레임)을 그리는 화가
//
// 시간 [t]를 받아서 그 순간의 화면을 그려요.
// 1초에 60번쯤 다시 불려서 움직이는 것처럼 보여요.
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../pixel/pixel_canvas.dart';
import '../pixel/pixel_font.dart';
import 'graveyard_art.dart';
import 'intro_timeline.dart';

/// 작은 도화지(192x108)를 화면에 얼마나 크게, 어디에 놓을지 계산해요.
class IntroLayout {
  IntroLayout(Size size) {
    final fit = (size.width / artW) < (size.height / artH)
        ? size.width / artW
        : size.height / artH;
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

/// 제목과 START의 위치 (도화지 칸 기준)
class TitlePlacement {
  static const int glyphScale = 2;
  static const int finalX = 9;
  static const int finalY = 30;

  /// 검은 화면에서 처음 나타날 때는 가운데에 와요.
  static int startX(TitleWord word) => (artW - word.width(glyphScale)) ~/ 2;
  static const int startY = 12;
  static const int menuX = 11;
  static const int menuY = 68;
  static Rect get languageButton => const Rect.fromLTWH(179, 2, 11, 11);
  static Rect get startButton =>
      const Rect.fromLTWH(menuX - 6.0, menuY - 5.0, 44, 15);
}

class IntroPainter extends CustomPainter {
  IntroPainter({
    required this.t,
    this.showNotice = false,
    this.english = false,
  });

  final double t;

  /// true면 영어 제목 "WICK", false면 한국어 제목 "심지"
  final bool english;

  /// START를 눌러서 "준비 중" 안내를 보여 줄 때 true
  final bool showNotice;

  static ui.Image? _sceneImage;

  /// 움직이지 않는 배경은 처음 한 번만 그려서 그림(Image)으로 저장해 둬요.
  static ui.Image _scene() {
    final cached = _sceneImage;
    if (cached != null) return cached;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    paintStaticScene(PixelCanvas(canvas));
    final image = recorder.endRecording().toImageSync(artW, artH);
    _sceneImage = image;
    return image;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFF000000));
    final layout = IntroLayout(size);
    canvas.save();
    canvas.translate(layout.offset.dx, layout.offset.dy);
    canvas.scale(layout.scale);
    canvas.clipRect(const Rect.fromLTWH(0, 0, artW * 1.0, artH * 1.0));
    final pc = PixelCanvas(canvas);

    final move = IntroTimeline.easeInOut(
      IntroTimeline.progress(t, IntroTimeline.moveStart, IntroTimeline.moveEnd),
    );

    if (move > 0) {
      // 1) 배경 그림
      canvas.drawImageRect(
        _scene(),
        const Rect.fromLTWH(0, 0, artW * 1.0, artH * 1.0),
        const Rect.fromLTWH(0, 0, artW * 1.0, artH * 1.0),
        Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false,
      );
      // 2) 움직이는 것들: 반짝이는 별, 안개, 등불 빛
      paintTwinkles(pc, t);
      paintFog(pc, t, 1);
      final lantern = IntroTimeline.progress(
        t,
        IntroTimeline.lanternStart,
        IntroTimeline.lanternEnd,
      );
      // 불이 붙을 때 한두 번 깜빡이며 켜져요.
      final ignite =
          lantern < 1 && lantern > 0.15 && lantern < 0.3 ? 0.3 : lantern;
      paintLanternLight(pc, t, ignite);
      // 3) 아직 드러나지 않은 아래쪽은 검게 가려요 (위에서부터 서서히 드러나요)
      _paintRevealMask(pc, move);
    }

    // 4) 제목 (검은 화면 위에서 먼저 나타나요)
    _paintTitle(pc, move);

    // 5) START
    if (t >= IntroTimeline.startShow) {
      final blinkOn = ((t - IntroTimeline.startShow) % 1.0) < 0.7;
      const x = TitlePlacement.menuX;
      const y = TitlePlacement.menuY;
      if (blinkOn) drawSmallText(pc, '>', x, y, const Color(0xFFFFC75A));
      drawSmallText(pc, 'START', x + 6, y, const Color(0xFFFFE9B8));
      pc.rect(
          x + 6, y + 7, smallTextWidth('START'), 1, const Color(0xFF6A5A8A));
    }

    // 5-1) 오른쪽 위 언어 버튼: 누르면 제목이 심지 <-> WICK으로 바뀌어요.
    if (t >= IntroTimeline.startShow) {
      final r = TitlePlacement.languageButton;
      final label = english ? 'KO' : 'EN';
      pc.rect(r.left.toInt(), r.top.toInt(), r.width.toInt(), r.height.toInt(),
          const Color(0xFF3B3259));
      pc.rect(r.left.toInt() + 1, r.top.toInt() + 1, r.width.toInt() - 2,
          r.height.toInt() - 2, const Color(0xFF0B0A18));
      drawSmallText(
        pc,
        label,
        r.left.toInt() + (r.width.toInt() - smallTextWidth(label)) ~/ 2,
        r.top.toInt() + 3,
        const Color(0xFFA99CCC),
      );
    }

    // 6) START를 누르면 뜨는 "준비 중" 상자 (게임 화면은 다음 단계에서 만들어요)
    if (showNotice) {
      const text = 'COMING SOON';
      final w = smallTextWidth(text) + 16;
      final bx = 127 - w ~/ 2; // 묘지 문 가운데
      const by = 46;
      pc.rect(bx - 1, by - 1, w + 2, 17, const Color(0xFF05040A));
      pc.rect(bx, by, w, 15, const Color(0xFFF2B35E));
      pc.rect(bx + 1, by + 1, w - 2, 13, const Color(0xFF0B0A18));
      drawSmallText(pc, text, bx + 8, by + 5, const Color(0xFFFFEBC0));
    }
    canvas.restore();

    // 7) 휴대폰을 세로로 들고 있으면, 그림 아래에 "가로로 돌려 보세요" 안내
    if (size.height > size.width && t >= IntroTimeline.done) {
      const hint = 'TURN YOUR PHONE SIDEWAYS';
      final hs = layout.scale < 1 ? 1.0 : layout.scale;
      final hw = smallTextWidth(hint) * hs;
      canvas.save();
      canvas.translate(
        ((size.width - hw) / 2).floorToDouble(),
        (layout.offset.dy + artH * layout.scale + 24).floorToDouble(),
      );
      canvas.scale(hs);
      drawSmallText(PixelCanvas(canvas), hint, 0, 0, const Color(0xFF6A6F99));
      canvas.restore();
    }
  }

  void _paintRevealMask(PixelCanvas pc, double move) {
    const band = 12; // 그림과 검은색이 섞이는 경계 두께
    final edge = -band + (artH + band * 2) * move;
    for (var y = 0; y < artH; y++) {
      final v = (edge - y) / band; // 1 이상이면 완전히 보임, 0 이하면 완전히 가림
      if (v >= 1) continue;
      if (v <= 0) {
        pc.rect(0, y, artW, 1, const Color(0xFF000000));
        continue;
      }
      for (var x = 0; x < artW; x++) {
        if (!ditherOn(x, y, v)) pc.px(x, y, const Color(0xFF000000));
      }
    }
  }

  void _paintTitle(PixelCanvas pc, double move) {
    final fade = IntroTimeline.progress(
      t,
      IntroTimeline.titleFadeStart,
      IntroTimeline.titleFadeEnd,
    );
    if (fade <= 0) return;
    // 투명도를 4단계로 끊어 옛날 게임처럼 '툭툭' 밝아지게 해요.
    final alpha = ((fade * 4).ceil() / 4).clamp(0.0, 1.0);
    final word = english ? titleEnglish : titleKorean;
    final startX = TitlePlacement.startX(word);
    final x = (startX + (TitlePlacement.finalX - startX) * move).round();
    final y = (TitlePlacement.startY +
            (TitlePlacement.finalY - TitlePlacement.startY) * move)
        .round();
    const s = TitlePlacement.glyphScale;
    final shadow = const Color(0xFF2A1838).withValues(alpha: alpha);
    final top = const Color(0xFFFFEBC0).withValues(alpha: alpha);
    final bottom = const Color(0xFFF2B35E).withValues(alpha: alpha);

    // 같은 모양을 오른쪽·아래로 한 칸씩 겹쳐 찍어서 획을 굵게 만들어요.
    void glyph(List<String> g, int gx) {
      final lower = [for (var i = 0; i < 6; i++) '', ...g.sublist(6)];
      for (final o in const [
        [2, 2],
        [1, 2],
        [2, 1]
      ]) {
        pc.bitmap(g, gx + o[0], y + o[1], shadow, scale: s);
      }
      for (final o in const [
        [0, 0],
        [1, 0],
        [0, 1],
        [1, 1]
      ]) {
        pc.bitmap(g.sublist(0, 6), gx + o[0], y + o[1], top, scale: s);
        pc.bitmap(lower, gx + o[0], y + o[1], bottom, scale: s);
      }
    }

    var gx = x;
    var wickX = x;
    for (var i = 0; i < word.glyphs.length; i++) {
      final g = word.glyphs[i];
      glyph(g, gx);
      if (i == word.wickGlyph) wickX = gx + word.wickCol * s;
      gx += (g.first.length + TitleWord.gap) * s;
    }

    // 세로획 위에 작은 불씨: 이름처럼 심지(wick)에 불이 붙어요.
    if (t >= IntroTimeline.wickLight) {
      final wx = wickX;
      final grow = IntroTimeline.progress(
          t, IntroTimeline.wickLight, IntroTimeline.wickLight + 0.5);
      final flick = (t * 8).floor() % 3;
      final h = grow < 0.5 ? 1 : (flick == 0 ? 4 : 3);
      pc.rect(wx, y - h - 1, 3, h,
          const Color(0xFFFF8A33).withValues(alpha: alpha));
      pc.rect(wx + 1, y - h, 1, h,
          const Color(0xFFFFC75A).withValues(alpha: alpha));
      if (h >= 3) {
        pc.px(wx + (flick == 1 ? 2 : 1), y - h - 2,
            const Color(0xFFFFE9B8).withValues(alpha: alpha));
      }
    }

    // 부제
    drawSmallText(
      pc,
      'THE LIGHTKEEPER',
      x,
      y + 12 * s + 4,
      const Color(0xFFA99CCC).withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(IntroPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.showNotice != showNotice ||
      oldDelegate.english != english;
}
