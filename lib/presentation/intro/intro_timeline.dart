// presentation 계층: 인트로 연출 시간표 (단위: 초)
//
// 12/20부터 인트로는 잼민이가 만든 인트로 HTML(wick_intro_타이틀애니메이션)을 그대로 쓴 그림이에요.
// tool/art/render_intro_frames.js가 HTML의 그리기 코드를 돌려서 1초에 15장씩 PNG로 뽑아 두었어요.
//   0 ~ 7.6초: 검은 화면 → 제목 "심지" → 묘지가 위에서부터 드러남 → 등불이 켜지고 START가 나타남
//   7.6초 뒤: 별이 반짝이고 START가 깜빡이는 2.5초짜리 그림을 계속 되풀이해요.
class IntroTimeline {
  IntroTimeline._();

  static const int fps = 15;

  /// 인트로가 끝나는 시간 (이후 화면을 누르면 START로 동작)
  static const double done = 7.6;

  /// 연출 부분 장수(0 ~ 7.6초)와 되풀이 부분 장수
  static const int introFrames = 115;
  static const int loopFrames = 38;
  static const int totalFrames = introFrames + loopFrames;

  /// [t]초에 보여 줄 그림 번호
  static int frameAt(double t) {
    if (t < done) return (t * fps).floor().clamp(0, introFrames - 1);
    return introFrames + ((t - done) * fps).floor() % loopFrames;
  }
}
