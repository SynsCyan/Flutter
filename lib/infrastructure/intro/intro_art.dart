// infrastructure 계층: 인트로(타이틀) 그림 불러오기
//
// assets/ui/intro/retriever.webp: 잼민이 최종 인트로의 글자 지운 골든 리트리버 배경 1280x720
// (데모는 리트리버만 하니까 리트리버 그림만 써요, 12/20 시안님 결정. 별 표시는 지웠어요, tool/art/intro_final.py).
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class IntroArt {
  IntroArt._();

  static ui.Image? title;
  static Future<ui.Image?>? _loading;

  static Future<ui.Image?> load() => _loading ??= _load();

  static Future<ui.Image?> _load() async {
    try {
      final data = await rootBundle.load('assets/ui/intro/retriever.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return title = (await codec.getNextFrame()).image;
    } catch (_) {
      return null; // 그림이 없으면 검은 화면에 시작만 돼요.
    }
  }
}
