import '../../domain/main/main_model.dart';

class MainService {
  Future<MainModel> fetchInitialData() async {
    // TODO: API 통신 또는 로컬 저장소 조회 로직 구현
    return const MainModel();
  }

  MainModel increment(MainModel current) {
    return current.copyWith(count: current.count + 1);
  }
}
