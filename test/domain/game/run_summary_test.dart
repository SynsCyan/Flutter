import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/domain/game/run_summary.dart';

void main() {
  test('걸린 시간은 분과 두 자리 초로 보여 줘요', () {
    RunSummary at(double s) => RunSummary(
        character: Character.fox, seconds: s, kills: 0, soulsLeft: 1, soulsMax: 4, ashOffered: 0);
    expect(at(247.9).timeText, '4분 07초');
    expect(at(59).timeText, '0분 59초');
  });

  test('캐릭터 이름은 시안님이 정한 이름이에요', () {
    expect(Character.values.map((c) => c.heroName), ['루멘', '엠버', '실크', '베른']);
  });
}
