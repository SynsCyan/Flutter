// presentation 계층: 키보드 조작 (컴퓨터에서 테스트할 때)
//
// - 화살표 키: 이동
// - D: 일반 공격 (누르고 있으면 계속 공격)
// - S: 랜턴 공격 (불꽃 던지기)
// - A: 특수키 (대화 / 선택 / 구르기, 잠긴 방에선 늘 구르기)
// - H: 영혼 넣기 (1초 누르고 있기)
// - Esc: 일시정지
//
// 예) 오른쪽 화살표와 아래 화살표를 같이 누르면 오른쪽 아래 대각선으로 걸어요.
import 'package:flutter/services.dart';

import '../../application/game/game_input.dart';
import '../../domain/game/geometry.dart';

class KeyboardControls {
  static const attack = LogicalKeyboardKey.keyD;
  static const flame = LogicalKeyboardKey.keyS;
  static const special = LogicalKeyboardKey.keyA;
  static const soul = LogicalKeyboardKey.keyH;
  static const pause = LogicalKeyboardKey.escape;

  /// 일시정지 화면에 보여 줄 안내 문구
  static const help = '화살표 이동 · D 공격 · S 랜턴 공격 · A 특수키 · H 영혼 넣기 · Esc 일시정지';

  final Set<LogicalKeyboardKey> _held = {};

  /// 키 하나가 눌리거나 떼질 때 불러요. 게임에서 쓰는 키면 true를 돌려줘요.
  bool handle(KeyEvent e, GameInput input, {required void Function() onPause}) {
    final key = e.logicalKey;
    if (e is KeyDownEvent) {
      _held.add(key);
      if (key == flame) input.pressFlame();
      if (key == special) input.pressSpecial();
      if (key == pause) onPause();
    } else if (e is KeyUpEvent) {
      _held.remove(key);
    }
    input.attackHeld = _held.contains(attack);
    input.soulHeld = _held.contains(soul);
    return _isGameKey(key);
  }

  /// 지금 눌려 있는 화살표 키로 정한 이동 방향 (안 누르면 0)
  Vec get move {
    var x = 0.0, y = 0.0;
    if (_held.contains(LogicalKeyboardKey.arrowLeft)) x -= 1;
    if (_held.contains(LogicalKeyboardKey.arrowRight)) x += 1;
    if (_held.contains(LogicalKeyboardKey.arrowUp)) y -= 1;
    if (_held.contains(LogicalKeyboardKey.arrowDown)) y += 1;
    return Vec(x, y).normalized;
  }

  static bool _isGameKey(LogicalKeyboardKey k) =>
      k == attack || k == flame || k == special || k == soul || k == pause ||
      k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight ||
      k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowDown;
}
