class StartGameModel {
  final String title;
  final int count;

  const StartGameModel({
    this.title = 'StartGame',
    this.count = 0,
  });

  StartGameModel copyWith({
    String? title,
    int? count,
  }) {
    return StartGameModel(
      title: title ?? this.title,
      count: count ?? this.count,
    );
  }
}
