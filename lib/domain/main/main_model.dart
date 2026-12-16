class MainModel {
  final String title;
  final int count;

  const MainModel({
    this.title = 'Main',
    this.count = 0,
  });

  MainModel copyWith({
    String? title,
    int? count,
  }) {
    return MainModel(
      title: title ?? this.title,
      count: count ?? this.count,
    );
  }
}
