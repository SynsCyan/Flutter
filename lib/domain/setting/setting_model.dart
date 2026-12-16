class SettingModel {
  final String title;
  final int count;

  const SettingModel({
    this.title = 'Setting',
    this.count = 0,
  });

  SettingModel copyWith({
    String? title,
    int? count,
  }) {
    return SettingModel(
      title: title ?? this.title,
      count: count ?? this.count,
    );
  }
}
