// application 계층: 플레이어 조작 입력
//
// 화면(presentation)의 조이스틱과 버튼이 여기에 값을 적고,
// FloorRun이 매 프레임 읽어 가요. 한 번 누르는 버튼(불꽃·특수키)은
// 읽으면 사라지게 해서 한 번 눌렀는데 두 번 쓰이지 않게 했어요.
import '../../domain/game/geometry.dart';

class GameInput {
  /// 이동 방향과 세기(길이 0~1).
  Vec move = Vec.zero;

  /// 공격 버튼을 누르고 있는지. 누르고 있으면 공격 간격마다 계속 휘둘러요.
  bool attackHeld = false;

  /// 영혼 넣기 버튼을 누르고 있는지(1초 길게 누르기).
  bool soulHeld = false;

  bool _flame = false;
  bool _special = false;

  void pressFlame() => _flame = true;
  void pressSpecial() => _special = true;

  bool takeFlame() {
    final v = _flame;
    _flame = false;
    return v;
  }

  bool takeSpecial() {
    final v = _special;
    _special = false;
    return v;
  }

  void clear() {
    move = Vec.zero;
    attackHeld = false;
    soulHeld = false;
    _flame = false;
    _special = false;
  }
}
