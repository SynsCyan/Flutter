// infrastructure 계층: 인트로(타이틀) 그림 불러오기
//
// assets/ui/intro_title.webp: 잼민이 새 인트로(원본 기반)의 골든 리트리버 타이틀 1280x720
// (데모는 리트리버만 하니까 리트리버 그림만 써요, 12/20 시안님 결정. 별 표시는 지웠어요).
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class IntroArt {
  IntroArt._();

  static ui.Image? title;
  static Future<ui.Image?>? _loading;

  static Future<ui.Image?> load() => _loading ??= _load();

  static Future<ui.Image?> _load() async {
    try {
      final data = await rootBundle.load('assets/ui/intro_title.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return title = (await codec.getNextFrame()).image;
    } catch (_) {
      return null; // 그림이 없으면 검은 화면에 시작만 돼요.
    }
  }
}
