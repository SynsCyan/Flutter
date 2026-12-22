// infrastructure 계층: 인트로(타이틀) 그림 불러오기
//
// assets/ui/intro/retriever.webp: 잼민이 최종 인트로의 글자 지운 골든 리트리버 배경 1280x720
// (데모는 리트리버만 하니까 리트리버 그림만 써요, 12/20 시안님 결정. 별 표시는 지웠어요, tool/art/intro_final.py).
// 12/22: 잼민이 인트로 문 수정판(wick_intro_최종_사운드포함_문수정.html)처럼 배경에서 철문 두 짝을 잘라 둬요.
// 철문 뒤 검은 부분은 투명하게 빼서, 문이 안쪽으로 열릴 때 쇠창살만 움직여요.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class IntroArt {
  IntroArt._();

  static ui.Image? title;

  /// 철문 왼쪽·오른쪽 짝(배경에서 잘라 낸 그림). 아직 없으면 null
  static ui.Image? gateLeft;
  static ui.Image? gateRight;

  // 철문 아치 자리(1280x720 기준, 문 수정판 숫자)
  static const int gateL = 755, gateR = 937, gateMid = 845, gateTop = 170, gateBot = 499;
  static Future<ui.Image?>? _loading;

  static Future<ui.Image?> load() => _loading ??= _load();

  static Future<ui.Image?> _load() async {
    try {
      final data = await rootBundle.load('assets/ui/intro/retriever.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final img = (await codec.getNextFrame()).image;
      await _cutGate(img);
      return title = img;
    } catch (_) {
      return null; // 그림이 없으면 검은 화면에 시작만 돼요.
    }
  }

  static Future<void> _cutGate(ui.Image img) async {
    try {
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return;
      final src = data.buffer.asUint8List();
      gateLeft = await _leaf(src, img.width, gateL, gateMid - gateL);
      gateRight = await _leaf(src, img.width, gateMid, gateR - gateMid);
    } catch (_) {
      // 문을 못 잘라도 인트로는 그대로 돌아요(문 대신 검게만 열려요).
    }
  }

  static Future<ui.Image> _leaf(Uint8List src, int stride, int x0, int w) {
    const h = gateBot - gateTop;
    final out = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final si = ((gateTop + y) * stride + x0 + x) * 4;
        final di = (y * w + x) * 4;
        final r = src[si], g = src[si + 1], b = src[si + 2];
        out[di] = r;
        out[di + 1] = g;
        out[di + 2] = b;
        // 문 뒤 깜깜한 부분(#05040A 근처)은 투명하게
        out[di + 3] = (r < 22 && g < 20 && b < 32) ? 0 : src[si + 3];
      }
    }
    return decodePixels(out, w, h);
  }

  static Future<ui.Image> decodePixels(Uint8List px, int w, int h) {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }
}
