// presentation 계층: 인트로 제목 판(320x180 도트)
//
// 12/20 밤 잼민이 최종 인트로 HTML의 drawTitle·drawUI·막(커튼) 그리기를 그대로 옮겼어요.
// 320x180 칸짜리 작은 판에 한 칸씩 색을 칠하고, 화면에서는 4배로 늘려 배경(1280x720) 위에 덮어요.
//   0.00~0.50초: 깜깜해요
//   0.50~1.50초: 큰 제목(WICK / 심지)이 바둑판 무늬로 나타나요
//   1.65초: 제목 위 심지에 불이 붙어요
//   2.60~5.90초: 위에서 아래로 막이 걷히며 배경이 보이고, 제목이 작아지며 왼쪽 위로 가요
//   5.45~6.45초: 부제 THE LIGHTKEEPER
//   6.40~7.60초: 오른쪽 위 EN/KO 버튼과 ▶ START(시작)
import 'dart:math' as math;
import 'dart:typed_data';

import 'intro_glyphs.dart';

class IntroTitleTimes {
  static const double blackEnd = 0.50, titleIn = 1.50, wickIgnite = 1.65;
  static const double revealStart = 2.60, revealEnd = 5.90, subIn = 5.45, subDone = 6.45;
  static const double uiIn = 6.40, uiDone = 7.60;
}

/// 자바스크립트 Math.round와 같은 반올림(0.5는 위로)
int _r(double v) => (v + 0.5).floor();

class _Buf {
  _Buf(this.w, this.h) : px = Uint32List(w * h);
  final int w, h;
  final Uint32List px; // 0xAARRGGBB

  void clear() => px.fillRange(0, px.length, 0);

  void rect(int x, int y, int rw, int rh, int c) {
    final x0 = math.max(0, x), y0 = math.max(0, y), x1 = math.min(w, x + rw), y1 = math.min(h, y + rh);
    for (var yy = y0; yy < y1; yy++) {
      px.fillRange(yy * w + x0, math.max(yy * w + x0, yy * w + x1), c);
    }
  }

  void dot(int x, int y, int c) {
    if (x >= 0 && y >= 0 && x < w && y < h) px[y * w + x] = c;
  }

  /// 다른 판을 [dw]x[dh]로 늘려(가장 가까운 칸) 붙여요. 빈 칸은 건너뛰어요.
  void draw(_Buf src, int dx, int dy, int dw, int dh) {
    for (var yy = math.max(0, dy); yy < math.min(h, dy + dh); yy++) {
      final sy = ((yy + 0.5 - dy) * src.h / dh).floor().clamp(0, src.h - 1);
      for (var xx = math.max(0, dx); xx < math.min(w, dx + dw); xx++) {
        final sx = ((xx + 0.5 - dx) * src.w / dw).floor().clamp(0, src.w - 1);
        final c = src.px[sy * src.w + sx];
        if (c != 0) px[yy * w + xx] = c;
      }
    }
  }
}

/// 제목 글자(WICK / 심지) 한 벌: 테두리·그림자·크림→호박색 그라데이션을 미리 칠해 둬요.
class _Wordmark {
  _Wordmark(List<List<String>> glyphs, int gap) {
    var total = 0, maxH = 0;
    for (final g in glyphs) {
      total += g[0].length + gap;
      maxH = math.max(maxH, g.length);
    }
    total -= gap;
    buf = _Buf(total + pad * 2, maxH + pad * 2);
    void plot(int dx, int dy, int Function(int r, int h, int k, List<String> g) color) {
      var gx = pad;
      for (final g in glyphs) {
        final h = g.length;
        for (var r = 0; r < h; r++) {
          for (var k = 0; k < g[r].length; k++) {
            if (g[r][k] == '1') buf.dot(gx + k + dx, pad + r + dy, color(r, h, k, g));
          }
        }
        gx += g[0].length + gap;
      }
    }

    plot(1, 2, (_, __, ___, ____) => 0xFF160E18);
    plot(2, 2, (_, __, ___, ____) => 0xFF160E18);
    plot(0, 2, (_, __, ___, ____) => 0xFF1E1128);
    for (var oy = -1; oy <= 1; oy++) {
      for (var ox = -1; ox <= 1; ox++) {
        if (ox == 0 && oy == 0) continue;
        plot(ox, oy, (_, __, ___, ____) => 0xFF2A1838);
      }
    }
    plot(0, 0, (r, h, k, g) {
      final aboveEmpty = r == 0 || g[r - 1][k] != '1';
      if (aboveEmpty && r < h * 0.45) return 0xFFFFF6D2;
      final t = r / (h - 1);
      if (t < 0.14) return 0xFFFFF6D2;
      if (t < 0.48) return 0xFFFFEBC0;
      if (t < 0.64) return 0xFFF7D78C;
      if (t < 0.88) return 0xFFF2B35E;
      return 0xFFD8903C;
    });
  }

  static const int pad = 3;
  late final _Buf buf;
}

class IntroTitleLayer {
  static const int w = 320, h = 180;
  final _Buf _out = _Buf(w, h);

  static final _Wordmark _wick = _Wordmark([serifWickW, serifWickI, serifWickC, serifWickK], 3);
  static final _Wordmark _shimji = _Wordmark([serifShim, serifJi], 5);
  static final double _wickFlameX =
      (_Wordmark.pad + serifWickW[0].length + 3 + serifWickI[0].length ~/ 2) - _wick.buf.w / 2;
  static final double _shimjiFlameX = (_Wordmark.pad + serifShim[0].length + 5 + 19) - _shimji.buf.w / 2;

  /// 오른쪽 위 EN/KO 버튼 자리(320x180)
  static const langButton = (x: w - 30, y: 8, w: 22, h: 19);

  static int _p(String name) => introPal[name]!;

  /// [elapsed]초 때의 판을 RGBA 바이트로 돌려줘요. [showTitle]이 false면(문이 열릴 때) 막만 그려요.
  Uint8List render(double elapsed, double t, {required bool english, bool showTitle = true}) {
    _out.clear();
    _curtain(elapsed);
    if (showTitle) {
      _title(elapsed, english);
      _ui(elapsed, english);
    }
    // 0xAARRGGBB → RGBA 바이트(리틀 엔디언에서 R,G,B,A 순서가 되게 바꿔 써요)
    final bytes = Uint8List(w * h * 4);
    for (var i = 0; i < _out.px.length; i++) {
      final c = _out.px[i];
      bytes[i * 4] = (c >> 16) & 0xFF;
      bytes[i * 4 + 1] = (c >> 8) & 0xFF;
      bytes[i * 4 + 2] = c & 0xFF;
      bytes[i * 4 + 3] = (c >> 24) & 0xFF;
    }
    return bytes;
  }

  void _curtain(double e) {
    if (e >= IntroTitleTimes.revealEnd) return;
    final abyss = _p('abyss');
    if (e <= IntroTitleTimes.revealStart) {
      _out.rect(0, 0, w, h, abyss);
      return;
    }
    final p = (e - IntroTitleTimes.revealStart) / (IntroTitleTimes.revealEnd - IntroTitleTimes.revealStart);
    final sweepY = p * (h + 34) - 16;
    for (var y = 0; y < h; y++) {
      final dist = y - sweepY;
      if (dist > 16) {
        _out.rect(0, y, w, 1, abyss);
      } else if (dist >= -16) {
        final th = (dist + 16) / 32 * 16;
        for (var x = 0; x < w; x++) {
          if (introBayer[y & 3][x & 3] < th) _out.dot(x, y, abyss);
        }
      }
    }
  }

  void _ditherDisc(double cx, double cy, double r, int col, int threshold) {
    final x0 = (cx - r).floor(), x1 = (cx + r).ceil(), y0 = (cy - r).floor(), y1 = (cy + r).ceil();
    final r2 = r * r;
    for (var y = y0; y <= y1; y++) {
      final dy2 = (y - cy) * (y - cy);
      if (dy2 > r2) continue;
      for (var x = x0; x <= x1; x++) {
        if ((x - cx) * (x - cx) + dy2 <= r2 && introBayer[y & 3][x & 3] < threshold) _out.dot(x, y, col);
      }
    }
  }

  void _flame(double x, double y, double t, double intensity, double scale) {
    if (intensity <= 0.01) return;
    final s = math.max(1.0, scale);
    final one = math.max(1, _r(s));
    _out.rect(_r(x), _r(y - 2 * s), one, (3 * s).ceil(), 0xFF1D141C);
    _out.dot(_r(x), _r(y - 3 * s), 0xFF4E3531);
    final f = math.sin(t * 14) * 0.5 + math.cos(t * 23) * 0.3;
    _ditherDisc(x, y - 6 * s, 16 * s * intensity + f * 0.5, _p('glow0'), 6);
    _ditherDisc(x, y - 6 * s, 11 * s * intensity + f * 0.4, _p('glow1'), 9);
    _ditherDisc(x, y - 6 * s, 7 * s * intensity + f * 0.3, _p('glow2'), 11);
    final frame = (t * 10).floor() % 4;
    final tipX = frame == 1 ? 1 : (frame == 3 ? -1 : 0);
    final tipH = frame == 2 ? -1 : 0;
    final g3 = _p('glow3'), g4 = _p('glow4'), g5 = _p('glow5');
    _out.rect(_r(x - 2 * s), _r(y - 5 * s), _r(5 * s), _r(3 * s), g3);
    _out.rect(_r(x - 2 * s), _r(y - 7 * s), _r(5 * s), _r(2 * s), g3);
    _out.rect(_r(x - 1 * s), _r(y - 9 * s), _r(3 * s), _r(2 * s), g3);
    _out.rect(_r(x + tipX * s), _r(y - (10 - tipH) * s), one, one, g3);
    _out.rect(_r(x + tipX * s), _r(y - (11 - tipH) * s), one, one, frame.isEven ? g3 : g4);
    _out.rect(_r(x - 1 * s), _r(y - 5 * s), _r(3 * s), _r(3 * s), g4);
    _out.rect(_r(x - 1 * s), _r(y - 7 * s), _r(3 * s), _r(2 * s), g4);
    _out.rect(_r(x), _r(y - 8 * s), one, one, g4);
    _out.rect(_r(x), _r(y - 5 * s), one, _r(2 * s), g5);
    _out.rect(_r(x), _r(y - 6 * s), one, one, g5);
    final sp = (t * 1.4) % 1;
    if (sp < 0.6) {
      _out.dot(_r(x + math.sin(t * 8) * 1.8 * s), _r(y - (12 + sp * 9) * s), sp < 0.3 ? g5 : g3);
    }
  }

  void _title(double t, bool en) {
    if (t < IntroTitleTimes.blackEnd) return;
    final fadeIn =
        ((t - IntroTitleTimes.blackEnd) / (IntroTitleTimes.titleIn - IntroTitleTimes.blackEnd)).clamp(0.0, 1.0);
    var glide = 0.0;
    if (t >= IntroTitleTimes.revealEnd) {
      glide = 1;
    } else if (t >= IntroTitleTimes.revealStart) {
      final p = (t - IntroTitleTimes.revealStart) / (IntroTitleTimes.revealEnd - IntroTitleTimes.revealStart);
      glide = p < 0.5 ? 2 * p * p : 1 - math.pow(-2 * p + 2, 2) / 2;
    }
    final mark = en ? _wick : _shimji;
    final scale = (en ? 1.55 : 1.50) + (1.0 - (en ? 1.55 : 1.50)) * glide;
    final cx = _r(160 + (82 - 160) * glide), cy = _r(82 + (53 - 82) * glide);
    final dw = _r(mark.buf.w * scale), dh = _r(mark.buf.h * scale);
    final dx = _r(cx - dw / 2), dy = _r(cy - dh / 2);
    final flame = t >= IntroTitleTimes.wickIgnite ? math.min(1.0, (t - IntroTitleTimes.wickIgnite) / 0.36) : 0.0;
    _flame(cx + (en ? _wickFlameX : _shimjiFlameX) * scale, dy + _Wordmark.pad * scale, t, flame, scale);
    _out.draw(mark.buf, dx, dy, dw, dh);
    if (fadeIn < 0.99) {
      final th = fadeIn * 16, abyss = _p('abyss');
      for (var y = dy; y < dy + dh; y++) {
        for (var x = dx; x < dx + dw; x++) {
          if (introBayer[y & 3][x & 3] >= th) _out.dot(x, y, abyss);
        }
      }
    }
    if (t >= IntroTitleTimes.subIn) {
      final subFade = math.min(1.0, (t - IntroTitleTimes.subIn) / (IntroTitleTimes.subDone - IntroTitleTimes.subIn));
      const sub = 'THE LIGHTKEEPER';
      final subW = _measure(sub, font4, 1);
      _text4(sub, _r(82 - subW / 2), en ? 69 : 71, 0xFFA99CCC, 0xFF2A1838, subFade, 1);
    }
  }

  int _measure(String s, Map<String, List<String>> font, int tracking) {
    var wd = 0;
    for (final ch in s.split('')) {
      final g = font[ch.toUpperCase()];
      wd += g != null ? g[0].length + tracking : 4;
    }
    return math.max(0, wd - tracking);
  }

  void _text4(String s, int x, int y, int col, int shadow, double fade, int tracking) {
    var cx = x;
    for (final ch in s.split('')) {
      final g = font4[ch.toUpperCase()];
      if (g == null) {
        cx += 4;
        continue;
      }
      for (var r = 0; r < g.length; r++) {
        for (var k = 0; k < g[r].length; k++) {
          if (g[r][k] != '1') continue;
          if (fade < 0.99 && introBayer[(y + r) & 3][(cx + k) & 3] >= fade * 16) continue;
          _out.dot(cx + k + 1, y + r + 1, shadow);
          _out.dot(cx + k, y + r, col);
        }
      }
      cx += g[0].length + tracking;
    }
  }

  List<String>? _small(String ch) => koSmall[ch] ?? font5[ch.toUpperCase()];

  int _measureSmall(String s) {
    var wd = 0;
    for (final ch in s.split('')) {
      final g = _small(ch);
      wd += g != null ? g[0].length + 1 : 4;
    }
    return math.max(0, wd - 1);
  }

  void _textSmall(String s, int x, int y, int col, int shadow) {
    var cx = x;
    for (final ch in s.split('')) {
      final g = _small(ch);
      if (g == null) {
        cx += 4;
        continue;
      }
      for (var r = 0; r < g.length; r++) {
        for (var k = 0; k < g[r].length; k++) {
          if (g[r][k] != '1') continue;
          _out.dot(cx + k + 1, y + r + 1, shadow);
          _out.dot(cx + k, y + r, col);
        }
      }
      cx += g[0].length + 1;
    }
  }

  void _ui(double t, bool en) {
    if (t < IntroTitleTimes.uiIn) return;
    final uiP = math.min(1.0, (t - IntroTitleTimes.uiIn) / (IntroTitleTimes.uiDone - IntroTitleTimes.uiIn));
    if (uiP <= 0) return;
    final b = langButton;
    if (introBayer[b.y & 3][b.x & 3] < uiP * 16) {
      _out.rect(b.x + 1, b.y, b.w - 2, b.h, _p('uiOut'));
      _out.rect(b.x, b.y + 1, b.w, b.h - 2, _p('uiOut'));
      _out.rect(b.x + 1, b.y + 1, b.w - 2, b.h - 2, _p('uiBorder'));
      _out.rect(b.x + 2, b.y + 2, b.w - 4, b.h - 4, _p('uiBg'));
      _out.rect(b.x + 2, b.y + 2, b.w - 4, 1, _p('uiBorderHi'));
      final lbl = en ? 'EN' : 'KO';
      _textSmall(lbl, b.x + _r((b.w - _measureSmall(lbl)) / 2), b.y + 6, _p('uiText'), _p('uiOut'));
    }
    final label = en ? 'START' : '시작';
    final total = 8 + _measureSmall(label);
    final sx = _r(82 - total / 2);
    const sy = 85;
    if ((t * 2.4).floor().isEven && uiP > 0.25) {
      for (var i = 0; i < 4; i++) {
        _out.rect(sx + i, sy + i, 1, 7 - i * 2, i == 0 ? _p('glow5') : _p('glow4'));
      }
    }
    _textSmall(label, sx + 8, sy, _p('titleCore'), _p('titleOut'));
  }
}
