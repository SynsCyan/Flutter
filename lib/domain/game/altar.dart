// domain 계층: 등불 제단과 특성
//
// 층 보스를 이기면 보스방에 등불 제단이 나타나요.
// - 보상 하나: 기름 가득(100) 또는 영혼 1칸 회복 중 하나 (층마다 1번)
// - 특성 두 개 중 하나 고르기 (보스 보상)
// - 들고 있는 재 바치기: 몇 번이든. 바친 재는 영구히 남아 메타 강화에 써요.
// 특성을 고르면 계단이 열려요.
import 'dart:math';

enum Trait {
  splittingFlame('갈라지는 불꽃', '불꽃이 세 갈래로 나가요'),
  emberRecovery('불씨 회수', '적을 잡으면 기름 +2'),
  slowingLight('느려지는 빛', '빛에 닿은 적이 20% 느려져요'),
  mothPowder('나방 분가루', '그림자 나방이 다가오지 않아요'),
  burningSteps('타는 발자국', '지나간 자리에 2초 동안 불이 남아요'),
  ashShield('재의 방패', '재 10개마다 공격 1번을 막아요'),
  guidingLight('길잡이 불빛', '층에 들어서면 모든 방 위치가 보여요'),
  lastFlame('최후의 불꽃', '영혼이 0이 되면 한 번 1칸으로 되살아나요');

  final String koreanName;
  final String description;
  const Trait(this.koreanName, this.description);
}

enum AltarReward { fullOil, soul }

class Altar {
  AltarReward? rewardTaken;
  Trait? traitChosen;
  final List<Trait> offeredTraits;
  int ashOffered = 0;

  Altar(this.offeredTraits);

  /// 이미 가진 특성은 빼고 무작위 2개를 골라요.
  factory Altar.roll(Random rng, Set<Trait> owned) {
    final pool = Trait.values.where((t) => !owned.contains(t)).toList()
      ..shuffle(rng);
    return Altar(pool.take(2).toList());
  }

  bool get canTakeReward => rewardTaken == null;
  bool get canChooseTrait => traitChosen == null && offeredTraits.isNotEmpty;

  /// 특성을 골라야 계단이 열려요.
  bool get stairsOpen => traitChosen != null;
}

/// 바친 재를 영구히 보관하는 곳(포트). 실제 저장은 infrastructure가 맡아요.
abstract class AshVault {
  Future<int> total();
  Future<void> add(int amount);
}
