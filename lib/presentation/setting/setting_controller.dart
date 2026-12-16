import 'package:flutter/foundation.dart';
import '../../domain/setting/setting_model.dart';
import '../../application/setting/setting_service.dart';

class SettingController extends ChangeNotifier {
  final SettingService _service;

  SettingController({SettingService? service})
      : _service = service ?? SettingService();

  SettingModel _state = const SettingModel();
  bool _isLoading = false;

  SettingModel get state => _state;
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
