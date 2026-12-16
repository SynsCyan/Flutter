import '../../domain/start_game/start_game_model.dart';

class StartGameService {
  Future<StartGameModel> fetchInitialData() async {
    // TODO: API 통신 또는 로컬 저장소 조회 로직 구현
    return const StartGameModel();
  }

  StartGameModel increment(StartGameModel current) {
    return current.copyWith(count: current.count + 1);
  }
}
