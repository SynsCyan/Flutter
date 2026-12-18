// domain 계층: 영혼(체력)
//
// - 맞으면 1칸 줄고, 맞은 뒤 1초 동안은 무적이에요.
// - 0칸이 되면 그 판이 끝나요.
import 'tuning.dart';

class Souls {
  int max;
  int current;
  double _invulnerable = 0;

  Souls(this.max) : current = max;

  bool get isDead => current <= 0;
  bool get isInvulnerable => _invulnerable > 0;

  void tick(double dt) {
    if (_invulnerable > 0) _invulnerable -= dt;
  }

  /// 잠깐 무적으로 만들어요(옆걸음 같은 회피에 써요).
  void grantInvulnerability(double seconds) {
    if (seconds > _invulnerable) _invulnerable = seconds;
  }

  /// 적에게 맞았을 때. 실제로 영혼이 줄었으면 true.
  bool takeHit() {
    if (isDead || isInvulnerable) return false;
    current--;
    _invulnerable = Tuning.invulnerableSeconds;
    return true;
  }

  /// 공포 스택처럼 무적과 상관없이 깎이는 피해.
  void loseOne() {
    if (current > 0) current--;
  }

  void heal(int n) => current = (current + n).clamp(0, max);

  /// 등불에 영혼 1칸 넣기. 마지막 1칸('타오르는 심지')은 다음 버전에서 넣어요.
  bool canFeedLantern() => current > 1;

  bool feedLantern() {
    if (!canFeedLantern()) return false;
    current--;
    return true;
  }
}
