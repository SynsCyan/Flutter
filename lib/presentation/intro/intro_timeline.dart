// presentation 계층: 인트로 연출 순서와 시간표 (단위: 초)
//
// 1) 검은 화면에 제목 "심지"가 나타나요.
// 2) 제목이 천천히 내려오면서, 위에서부터 묘지 그림이 드러나요.
// 3) 주인공의 등불이 켜지고, START 글자가 깜빡여요.
class IntroTimeline {
  static const double titleFadeStart = 0.5;
  static const double titleFadeEnd = 2.0;
  static const double wickLight = 1.7; // 제목 위 작은 불씨가 켜지는 때
  static const double moveStart = 2.6;
  static const double moveEnd = 6.8;
  static const double lanternStart = 6.4;
  static const double lanternEnd = 7.4;
  static const double startShow = 7.6;

  /// 인트로가 끝나는 시간 (이후 화면을 누르면 START로 동작)
  static const double done = startShow;

  /// a~b 구간에서 지금이 몇 %인지 (0~1)
  static double progress(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// 부드럽게 출발하고 부드럽게 멈추는 움직임
  static double easeInOut(double x) =>
      x < 0.5 ? 4 * x * x * x : 1 - _cube(-2 * x + 2) / 2;

  static double _cube(double v) => v * v * v;
}
