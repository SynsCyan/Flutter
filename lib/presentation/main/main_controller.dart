import 'package:flutter/foundation.dart';
import '../../domain/main/main_model.dart';
import '../../application/main/main_service.dart';

class MainController extends ChangeNotifier {
  final MainService _service;

  MainController({MainService? service})
      : _service = service ?? MainService();

  MainModel _state = const MainModel();
  bool _isLoading = false;

  MainModel get state => _state;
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
