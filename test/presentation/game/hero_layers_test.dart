// 맨손 캐릭터 + 무기 겹쳐 그리기 표가 빠짐없는지 봐요(12/22).
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/domain/game/weapon.dart';
import 'package:hello_world/infrastructure/game/layer_data.dart';
import 'package:hello_world/presentation/game/hero_layers.dart';

void main() {
  test('모든 무기에 자세 시트와 쥐는 자리가 있어요', () {
    for (final w in Weapon.values) {
      expect(layerPoses, contains(HeroLayers.poseFor(w)), reason: '$w');
      expect(weaponGrips, contains(HeroLayers.spriteFor(w)), reason: '$w');
    }
    expect(weaponGrips, contains('lantern'));
  });

  test('캐릭터 4종 모두 자세마다 네 방향 서기·걷기·준비·공격 칸에 손 위치가 있어요', () {
    expect(layerChars, containsAll(Character.values.map((c) => c.spriteName)));
    for (final who in layerChars) {
      for (final pose in layerPoses) {
        for (final d in layerDirs) {
          for (final f in ['0', '1', 'wind', 'hit']) {
            final h = layerHands['$who/$pose/$d/$f'];
            expect(h, isNotNull, reason: '$who/$pose/$d/$f');
            expect(h![0], inInclusiveRange(0, layerCellW.toDouble()));
            expect(h[1], inInclusiveRange(0, layerCellH.toDouble()));
          }
        }
      }
    }
  });

  test('한손검 휘두르기: 오른쪽을 볼 땐 위로 들었다가 앞아래로, 왼쪽은 거울처럼', () {
    const right = 0.0;
    final windR = HeroLayers.weaponRotation(Weapon.oneHandSword, 'wind', 'right', right, true);
    final hitR = HeroLayers.weaponRotation(Weapon.oneHandSword, 'hit', 'right', right, true);
    expect(windR, closeTo(right - 1.6 + 1.5708, 1e-3));
    expect(hitR, closeTo(right + 0.7 + 1.5708, 1e-3));
    const left = 3.14159;
    final windL = HeroLayers.weaponRotation(Weapon.oneHandSword, 'wind', 'left', left, false);
    expect(windL, closeTo(left + 1.6 + 1.5708, 1e-3));
  });
}
