// domain 계층: 게임 안의 위치와 방향을 나타내는 작은 도구
//
// Flame에도 Vector2가 있지만, domain은 Flame을 몰라야 해서 따로 만들었어요.
// 예) const Vec(2, 3) + const Vec(1, 0) → Vec(3, 3)
import 'dart:math' as math;

/// 2차원 위치(또는 방향). 단위는 픽셀이에요. (타일 1칸 = 16픽셀)
class Vec {
  final double x;
  final double y;

  const Vec(this.x, this.y);

  static const zero = Vec(0, 0);

  Vec operator +(Vec o) => Vec(x + o.x, y + o.y);
  Vec operator -(Vec o) => Vec(x - o.x, y - o.y);
  Vec operator *(double k) => Vec(x * k, y * k);

  double get length => math.sqrt(x * x + y * y);

  double distanceTo(Vec o) => (this - o).length;

  /// 길이를 1로 맞춘 방향. 길이가 0이면 그대로 0이에요.
  Vec get normalized {
    final l = length;
    return l == 0 ? Vec.zero : Vec(x / l, y / l);
  }

  /// 방향을 각도(라디안)로. 오른쪽이 0, 아래가 +π/2예요.
  double get angle => math.atan2(y, x);

  /// 시계 반대 방향으로 90도 돌린 방향(옆걸음에 써요).
  Vec get perpendicular => Vec(y, -x);

  @override
  bool operator ==(Object other) =>
      other is Vec && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Vec(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})';
}

/// 위·아래·왼쪽·오른쪽 네 방향. 방과 방을 잇는 문에 써요.
enum Dir {
  up(0, -1),
  down(0, 1),
  left(-1, 0),
  right(1, 0);

  final int dx;
  final int dy;
  const Dir(this.dx, this.dy);

  Dir get opposite => switch (this) {
        Dir.up => Dir.down,
        Dir.down => Dir.up,
        Dir.left => Dir.right,
        Dir.right => Dir.left,
      };
}

/// 두 각도의 차이(0~π).
double angleBetween(double a, double b) {
  var d = (a - b) % (2 * math.pi);
  if (d < 0) d += 2 * math.pi;
  return d > math.pi ? 2 * math.pi - d : d;
}
