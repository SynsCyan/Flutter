// domain 계층: 설정을 어디에 적어 두는지의 약속(인터페이스)
// 실제로 휴대폰에 적는 일은 infrastructure의 PrefsSettingStore가 해요. 테스트는 MemorySettingStore를 써요.
import 'setting_model.dart';

abstract class SettingStore {
  Future<SettingModel> load();
  Future<void> save(SettingModel value);
}

class MemorySettingStore implements SettingStore {
  MemorySettingStore([this.value = const SettingModel()]);
  SettingModel value;
  int saves = 0;

  @override
  Future<SettingModel> load() async => value;

  @override
  Future<void> save(SettingModel v) async {
    value = v;
    saves++;
  }
}
