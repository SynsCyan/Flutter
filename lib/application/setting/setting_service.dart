// application 계층: 환경 설정을 읽고 바꾸는 일
//
// 설정이 바뀌면 (1) 소리 재생기에 바로 알려 주고 (2) 저장소에 적어 둬요.
// 로비 소리 버튼과 설정 창이 같은 값을 쓰도록 앱 전체가 하나(SettingService.current)를 함께 써요.
import 'package:flutter/foundation.dart';

import '../../domain/setting/setting_model.dart';
import '../../domain/setting/setting_store.dart';
import '../audio/sound_player.dart';

class SettingService extends ChangeNotifier {
  SettingService({SettingStore? store}) : _store = store ?? MemorySettingStore();

  /// 앱 전체가 함께 쓰는 설정. main.dart에서 진짜 저장소를 쓰는 걸로 바꿔 끼워요.
  static SettingService current = SettingService();

  final SettingStore _store;
  SettingModel _value = const SettingModel();
  SettingModel get value => _value;

  /// 저장해 둔 설정을 읽어서 소리에 적용해요(앱을 켤 때 한 번).
  Future<void> load() async {
    _value = await _store.load();
    _apply();
    notifyListeners();
  }

  void update(SettingModel next) {
    if (next == _value) return;
    _value = next;
    _apply();
    notifyListeners();
    _store.save(next);
  }

  void toggleSound() => update(_value.copyWith(soundOn: !_value.soundOn));
  void setMusicVolume(double v) => update(_value.copyWith(musicVolume: v));
  void setSfxVolume(double v) => update(_value.copyWith(sfxVolume: v));
  void toggleAmbience() => update(_value.copyWith(ambience: !_value.ambience));

  void _apply() {
    final s = Sounds.current;
    s.muted = !_value.soundOn;
    s.musicVolume = _value.musicVolume;
    s.sfxVolume = _value.sfxVolume;
  }
}
