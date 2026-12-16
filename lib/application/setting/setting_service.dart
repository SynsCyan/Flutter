import '../../domain/setting/setting_model.dart';

class SettingService {
  Future<SettingModel> fetchInitialData() async {
    // TODO: API 통신 또는 로컬 저장소 조회 로직 구현
    return const SettingModel();
  }

  SettingModel increment(SettingModel current) {
    return current.copyWith(count: current.count + 1);
  }
}
