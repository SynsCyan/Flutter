// infrastructure 계층: flame_audio로 진짜 소리를 틀어요(12/21 시안님 허락).
// 효과음은 FlameAudio.play, 배경음은 FlameAudio.bgm(반복)을 써요. 파일은 assets/audio/에 있어요.
// 12/22: 효과음·배경음 모두 파일이 여러 개면 그중 하나를 무작위로 골라요.
// 배경음은 곡이 커서 미리 읽지 않고, 그 장면에 들어갈 때 읽어요.
import 'dart:math';

import 'package:flame_audio/flame_audio.dart';

import '../../application/audio/sound_player.dart';
import '../../domain/audio/sound.dart';

class FlameSoundPlayer implements SoundPlayer {
  FlameSoundPlayer({Random? rng}) : _rng = rng ?? Random();

  static const double sfxVolume = 0.8;
  static const double bgmVolume = 0.5;

  final Random _rng;
  bool _muted = false;
  Bgm? _wanted;
  Bgm? _playing;
  bool _ready = false;

  /// 효과음 파일을 미리 읽어 둬요(첫 소리가 늦게 나지 않게).
  Future<void> preload() async {
    try {
      FlameAudio.bgm.initialize();
      await FlameAudio.audioCache.loadAll([for (final s in Sfx.values) ...s.paths]);
    } catch (_) {
      // 소리를 못 읽어도 게임은 그대로 해요.
    }
    _ready = true;
    _apply();
  }

  String _pick(List<String> paths) => paths[_rng.nextInt(paths.length)];

  @override
  void play(Sfx sfx, {double volume = 1}) {
    if (_muted || !_ready) return;
    FlameAudio.play(_pick(sfx.paths), volume: (sfxVolume * volume).clamp(0.0, 1.0))
        .catchError((_) => AudioPlayer());
  }

  @override
  void loop(Bgm? bgm) {
    _wanted = bgm;
    _apply();
  }

  void _apply() {
    if (!_ready) return;
    final target = _muted ? null : _wanted;
    if (target == _playing) return; // 같은 장면이면 지금 곡을 계속 틀어요
    _playing = target;
    try {
      if (target == null) {
        FlameAudio.bgm.stop();
      } else {
        // 장면에 들어올 때마다 그 장면 곡 중 하나를 무작위로 골라요.
        // 웹에서는 화면을 한 번 누르기 전엔 소리가 막혀서 실패할 수 있어요.
        // 실패하면 다음 loop 요청 때 다시 틀어요(화면은 매 프레임·누를 때마다 loop를 불러요).
        FlameAudio.bgm.play(_pick(target.paths), volume: bgmVolume).catchError((_) {
          if (_playing == target) _playing = null;
        });
      }
    } catch (_) {}
  }

  @override
  bool get muted => _muted;

  @override
  set muted(bool value) {
    _muted = value;
    _apply();
  }
}
