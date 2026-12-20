// infrastructure 계층: 인트로 그림(프레임) 불러오기
//
// assets/intro/ko/, assets/intro/en/ 에 있는 f000.png ~ f152.png를 읽어 둬요.
// 그림이 아직 안 읽혔으면(테스트 중이거나 불러오는 중) 그 칸은 null이고, 화면은 검게 보여요.
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class IntroFrames {
  IntroFrames._(this.language, this.count) : _frames = List<ui.Image?>.filled(count, null);

  final String language; // 'ko' 또는 'en'
  final int count;
  final List<ui.Image?> _frames;

  /// 모든 그림을 다 읽으면 끝나요(테스트·미리 읽기용).
  late final Future<void> ready;

  static final Map<String, IntroFrames> _cache = {};

  /// [language] 그림 모음. 처음 부르면 뒤에서 차례로 읽기 시작해요.
  static IntroFrames of(String language, int count, {void Function()? onLoaded}) {
    final existing = _cache[language];
    if (existing != null) return existing;
    final f = _cache[language] = IntroFrames._(language, count);
    f.ready = f._load(onLoaded);
    return f;
  }

  Future<void> _load(void Function()? onLoaded) async {
    for (var i = 0; i < count; i++) {
      try {
        final data = await rootBundle.load('assets/intro/$language/f${i.toString().padLeft(3, '0')}.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        _frames[i] = (await codec.getNextFrame()).image;
        onLoaded?.call();
      } catch (_) {
        // 한 장이 없어도 인트로는 돌아가요(그 장면만 검게 보여요).
      }
    }
  }

  /// [i]번 그림. 아직 안 읽혔으면 가장 가까운 앞 그림을 줘요.
  ui.Image? operator [](int i) {
    for (var k = i; k >= 0; k--) {
      final img = _frames[k.clamp(0, count - 1)];
      if (img != null) return img;
    }
    return null;
  }
}
