// application 계층: 소리를 트는 일의 약속(인터페이스).
// 게임 규칙(FloorRun)과 화면은 이 약속만 알고, 실제 재생은 infrastructure의 FlameSoundPlayer가 해요.
// 테스트에서는 아무 소리도 안 내는 SilentSoundPlayer를 써요.
import '../../domain/audio/sound.dart';

abstract class SoundPlayer {
  /// 효과음 한 번.
  void play(Sfx sfx, {double volume = 1});

  /// 배경 소리를 바꿔요. null이면 멈춰요. 같은 걸 다시 부르면 그대로 둬요.
  void loop(Bgm? bgm);

  /// 소리 끄기(로비 소리 버튼·설정 화면).
  bool get muted;
  set muted(bool value);

  /// 배경음·효과음 볼륨(0~1, 설정 창). 12/23
  double get musicVolume;
  set musicVolume(double value);
  double get sfxVolume;
  set sfxVolume(double value);
}

/// 아무 소리도 안 내요(테스트, 소리 기능이 없는 곳).
class SilentSoundPlayer implements SoundPlayer {
  final List<Sfx> played = [];
  Bgm? current;
  @override
  bool muted = false;
  @override
  double musicVolume = 0.55;
  @override
  double sfxVolume = 0.75;

  @override
  void play(Sfx sfx, {double volume = 1}) {
    if (!muted) played.add(sfx);
  }

  @override
  void loop(Bgm? bgm) => current = bgm;
}

/// 앱 전체가 함께 쓰는 소리 재생기. main.dart에서 진짜 재생기로 바꿔 끼워요.
class Sounds {
  static SoundPlayer current = SilentSoundPlayer();
}
