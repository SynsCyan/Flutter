class RavenMerchantModel {
  final String title;
  final int count;

  const RavenMerchantModel({
    this.title = 'RavenMerchant',
    this.count = 0,
  });

  RavenMerchantModel copyWith({
    String? title,
    int? count,
  }) {
    return RavenMerchantModel(
      title: title ?? this.title,
      count: count ?? this.count,
    );
  }
}
