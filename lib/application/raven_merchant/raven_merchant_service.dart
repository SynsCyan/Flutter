import '../../domain/raven_merchant/raven_merchant_model.dart';

class RavenMerchantService {
  Future<RavenMerchantModel> fetchInitialData() async {
    // TODO: API 통신 또는 로컬 저장소 조회 로직 구현
    return const RavenMerchantModel();
  }

  RavenMerchantModel increment(RavenMerchantModel current) {
    return current.copyWith(count: current.count + 1);
  }
}
