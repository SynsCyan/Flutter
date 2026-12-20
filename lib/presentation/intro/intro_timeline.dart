// presentation 계층: 인트로 시간표(잼민이 새 인트로 HTML과 같은 숫자)
//
// 타이틀 화면을 보여 주다가, 누르면(시작) 이렇게 흘러가요.
//   0.00~0.85초: 철문이 열리며 안쪽에서 따뜻한 빛이 새어 나와요
//   0.15~1.10초: 화면이 문 쪽으로 다가가요(최대 1.75배)
//   0.72~1.27초: 바둑판 무늬로 검게 덮여요
//   1.28초: 메인 화면(로비)으로 가요
class IntroTimeline {
  IntroTimeline._();

  static const double end = 1.28;

  static double open(double p) => (p / 0.85).clamp(0.0, 1.0);
  static double zoom(double p) => ((p - 0.15) / 0.95).clamp(0.0, 1.0);
  static double dither(double p) => ((p - 0.72) / 0.55).clamp(0.0, 1.0);
}
