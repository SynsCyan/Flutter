// domain 계층: 환경 설정 값 (12/23 잼민이 로비 HTML의 "환경 설정" 창)
//
// 소리 켜기, 배경음 볼륨, 효과음 볼륨, 로비 안개·반딧불이 연출. 볼륨은 0(안 들림)~1(가장 큼)이에요.
// 기본값은 HTML과 같아요: 배경음 55%, 효과음 75%.
class SettingModel {
  final bool soundOn;
  final double musicVolume;
  final double sfxVolume;

  /// 로비의 안개·반딧불이 같은 꾸밈 연출(끄면 화면이 덜 움직여요)
  final bool ambience;

  const SettingModel({
    this.soundOn = true,
    this.musicVolume = 0.55,
    this.sfxVolume = 0.75,
    this.ambience = true,
  });

  static double _clamp(double v) => v.isNaN ? 0 : v.clamp(0.0, 1.0).toDouble();

  SettingModel copyWith({bool? soundOn, double? musicVolume, double? sfxVolume, bool? ambience}) {
    return SettingModel(
      soundOn: soundOn ?? this.soundOn,
      musicVolume: _clamp(musicVolume ?? this.musicVolume),
      sfxVolume: _clamp(sfxVolume ?? this.sfxVolume),
      ambience: ambience ?? this.ambience,
    );
  }

  /// 화면에 보여 줄 퍼센트(예: 55%)
  static String percent(double v) => '${(_clamp(v) * 100).round()}%';

  @override
  bool operator ==(Object other) =>
      other is SettingModel &&
      other.soundOn == soundOn &&
      other.musicVolume == musicVolume &&
      other.sfxVolume == sfxVolume &&
      other.ambience == ambience;

  @override
  int get hashCode => Object.hash(soundOn, musicVolume, sfxVolume, ambience);
}
