// infrastructure 계층: 인트로 그림(프레임) 불러오기
//
// assets/intro/intro_ko.png, intro_en.png: 잼민이 인트로 HTML을 15프레임/초로 뽑은 153장을
// 13칸 x 12줄로 묶은 한 장짜리 그림이에요(tool/art/pack_intro_atlas.py). 한 칸은 320x180이에요.
// 그림이 아직 안 읽혔으면 null이고, 화면은 검게 보여요.
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

/// 묶음 그림 [image] 안의 한 칸 [src]
class IntroFrame {
  const IntroFrame(this.image, this.src);
  final ui.Image image;
  final ui.Rect src;
}

class IntroFrames {
  IntroFrames._(this.language, this.count);

  static const int cols = 13;
  static const double frameW = 320, frameH = 180;

  final String language; // 'ko' 또는 'en'
  final int count;
  ui.Image? _atlas;

  /// 그림을 다 읽으면 끝나요(테스트·미리 읽기용).
  late final Future<void> ready;

  static final Map<String, IntroFrames> _cache = {};

  /// [language] 그림 모음. 처음 부르면 뒤에서 읽기 시작해요.
  static IntroFrames of(String language, int count, {void Function()? onLoaded}) {
    final existing = _cache[language];
    if (existing != null) return existing;
    final f = _cache[language] = IntroFrames._(language, count);
    f.ready = f._load(onLoaded);
    return f;
  }

  Future<void> _load(void Function()? onLoaded) async {
    try {
      final data = await rootBundle.load('assets/intro/intro_$language.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      _atlas = (await codec.getNextFrame()).image;
      onLoaded?.call();
    } catch (_) {
      // 그림이 없어도 인트로는 돌아가요(화면이 검게 보여요).
    }
  }

  /// [i]번 그림
  IntroFrame? operator [](int i) {
    final a = _atlas;
    if (a == null) return null;
    final k = i.clamp(0, count - 1);
    return IntroFrame(a, ui.Rect.fromLTWH((k % cols) * frameW, (k ~/ cols) * frameH, frameW, frameH));
  }
}
