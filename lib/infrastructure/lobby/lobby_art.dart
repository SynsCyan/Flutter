// infrastructure 계층: 메인 화면(로비) 그림 불러오기
//
// 12/20 잼민이 새 로비(원본 그래픽 레이어)에서 꺼낸 그림이에요(tool/art/lobby_layers.py).
// - assets/ui/lobby_bg.webp: 1280x720 배경(오른쪽 아래 잼민이 별 표시는 수풀로 덮었어요)
// - lobby_layer_<id>.png: 떼어 낸 캐릭터·까마귀·철문 그림
// - lobby_rim_<id>.png, lobby_glow_<id>.png: 고르면 그리는 둘레 빛(그림 모양 그대로, 사방 [rimPad]픽셀 크게)
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class LobbyImages {
  LobbyImages(this.background);
  final ui.Image background;
  final Map<String, ui.Image> layers = {};
  final Map<String, ui.Image> rims = {};
  final Map<String, ui.Image> glows = {};

  /// 둘레 빛 그림이 떼어 낸 그림보다 사방으로 큰 픽셀 수
  static const double rimPad = 12;
}

class LobbyArt {
  LobbyArt._();

  static const ids = ['fox', 'retriever', 'cat', 'bear', 'raven', 'gate'];

  static LobbyImages? current;
  static Future<LobbyImages?>? _loading;

  static Future<LobbyImages?> load() => _loading ??= _load();

  static Future<ui.Image> _image(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<LobbyImages?> _load() async {
    try {
      final art = LobbyImages(await _image('assets/ui/lobby_bg.webp'));
      for (final id in ids) {
        art.layers[id] = await _image('assets/ui/lobby_layer_$id.png');
        art.rims[id] = await _image('assets/ui/lobby_rim_$id.png');
        art.glows[id] = await _image('assets/ui/lobby_glow_$id.png');
      }
      return current = art;
    } catch (_) {
      return null; // 그림이 없으면 어두운 화면에 누를 곳만 그려요.
    }
  }
}
