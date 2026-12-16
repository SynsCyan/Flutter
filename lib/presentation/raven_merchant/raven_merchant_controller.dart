import 'package:flutter/foundation.dart';
import '../../domain/raven_merchant/raven_merchant_model.dart';
import '../../application/raven_merchant/raven_merchant_service.dart';

class RavenMerchantController extends ChangeNotifier {
  final RavenMerchantService _service;

  RavenMerchantController({RavenMerchantService? service})
      : _service = service ?? RavenMerchantService();

  RavenMerchantModel _state = const RavenMerchantModel();
  bool _isLoading = false;

  RavenMerchantModel get state => _state;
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
