// infrastructure 계층: 메인 화면(로비) 그림 불러오기
//
// 12/20 밤 잼민이 최종 로비에서 꺼낸 그림이에요(tool/art/lobby_final.py).
// - assets/ui/lobby/bg.webp: 1280x720 빈 배경(캐릭터 없이)
// - <id>.png: 캐릭터 4명·까마귀 상인, <id>_outer.png / <id>_inner.png: 고르면 그리는 둘레(사방 [pad]픽셀 크게)
// 누른 곳이 그림의 빈 곳인지 알려고 그림마다 알파(투명도) 값을 한 번 읽어 둬요.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class LobbyImages {
  LobbyImages(this.background);
  final ui.Image background;
  final Map<String, ui.Image> sprites = {};
  final Map<String, ui.Image> outer = {};
  final Map<String, ui.Image> inner = {};
  final Map<String, ByteData> _alpha = {};

  /// 둘레 그림이 캐릭터 그림보다 사방으로 큰 픽셀 수
  static const double pad = 8;

  /// [id] 그림의 (x, y) 점이 보이는 곳이면 true
  bool solidAt(String id, int x, int y) {
    final img = sprites[id], data = _alpha[id];
    if (img == null || data == null || x < 0 || y < 0 || x >= img.width || y >= img.height) return false;
    return data.getUint8((y * img.width + x) * 4 + 3) > 20;
  }
}

class LobbyArt {
  LobbyArt._();

  static const ids = ['fox', 'retriever', 'cat', 'bear', 'raven'];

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
      final art = LobbyImages(await _image('assets/ui/lobby/bg.webp'));
      for (final id in ids) {
        final img = await _image('assets/ui/lobby/$id.png');
        art.sprites[id] = img;
        art.outer[id] = await _image('assets/ui/lobby/${id}_outer.png');
        art.inner[id] = await _image('assets/ui/lobby/${id}_inner.png');
        final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (bytes != null) art._alpha[id] = bytes;
      }
      return current = art;
    } catch (_) {
      return null; // 그림이 없으면 어두운 화면에 누를 곳만 그려요.
    }
  }
}
