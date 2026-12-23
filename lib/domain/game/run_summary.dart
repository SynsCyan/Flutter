// domain 계층: 한 판을 마쳤을 때 보여 줄 기록
//
// 12/23 "데모 끝" 안내 화면에서 써요. 게임 규칙은 없고, 숫자를 보기 좋게 바꾸는 일만 해요.
import 'altar.dart';
import 'character.dart';
import 'relic.dart';

class RunSummary {
  final Character character;

  /// 한 판에 걸린 시간(초)
  final double seconds;

  /// 쓰러뜨린 적 수(보스 포함)
  final int kills;
  final int soulsLeft;
  final int soulsMax;

  /// 제단에 바친 재(로비에 저장돼요)
  final int ashOffered;
  final List<Relic> relics;
  final List<Trait> traits;

  const RunSummary({
    required this.character,
    required this.seconds,
    required this.kills,
    required this.soulsLeft,
    required this.soulsMax,
    required this.ashOffered,
    this.relics = const [],
    this.traits = const [],
  });

  /// 예: 4분 07초
  String get timeText {
    final total = seconds.floor();
    final m = total ~/ 60;
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m분 $s초';
  }
}
