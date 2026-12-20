// infrastructure 계층: 메인 화면(로비) 그림 불러오기
//
// assets/ui/lobby_bg.webp: 잼민이 로비 HTML 안에 들어 있던 1280x720 그림을 꺼낸 거예요
// (오른쪽 아래 잼민이 별 표시는 옆 수풀로 덮었어요).
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class LobbyArt {
  LobbyArt._();

  static ui.Image? background;
  static Future<ui.Image?>? _loading;

  static Future<ui.Image?> load() => _loading ??= _load();

  static Future<ui.Image?> _load() async {
    try {
      final data = await rootBundle.load('assets/ui/lobby_bg.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return background = (await codec.getNextFrame()).image;
    } catch (_) {
      return null; // 그림이 없으면 어두운 화면에 누를 곳만 그려요.
    }
  }
}
