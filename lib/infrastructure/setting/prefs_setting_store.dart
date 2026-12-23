// infrastructure 계층: 설정을 휴대폰 안 작은 저장소(shared_preferences)에 적어 둬요.
// 앱을 껐다 켜도 소리·볼륨·연출 설정이 그대로예요.
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/setting/setting_model.dart';
import '../../domain/setting/setting_store.dart';

class PrefsSettingStore implements SettingStore {
  static const _sound = 'setting.soundOn', _music = 'setting.musicVolume';
  static const _sfx = 'setting.sfxVolume', _ambience = 'setting.ambience';

  @override
  Future<SettingModel> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      const d = SettingModel();
      return d.copyWith(
        soundOn: p.getBool(_sound),
        musicVolume: p.getDouble(_music),
        sfxVolume: p.getDouble(_sfx),
        ambience: p.getBool(_ambience),
      );
    } catch (_) {
      return const SettingModel();
    }
  }

  @override
  Future<void> save(SettingModel v) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_sound, v.soundOn);
      await p.setDouble(_music, v.musicVolume);
      await p.setDouble(_sfx, v.sfxVolume);
      await p.setBool(_ambience, v.ambience);
    } catch (_) {}
  }
}
