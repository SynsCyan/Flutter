import 'package:flutter/foundation.dart';
import '../../domain/start_game/start_game_model.dart';
import '../../application/start_game/start_game_service.dart';

class StartGameController extends ChangeNotifier {
  final StartGameService _service;

  StartGameController({StartGameService? service})
      : _service = service ?? StartGameService();

  StartGameModel _state = const StartGameModel();
  bool _isLoading = false;

  StartGameModel get state => _state;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      _state = await _service.fetchInitialData();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void incrementCount() {
    _state = _service.increment(_state);
    notifyListeners();
  }
}
