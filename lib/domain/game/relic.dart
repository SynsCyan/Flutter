// domain 계층: 유물
//
// 유물은 숫자를 조금씩 바꾸는 물건이에요(규칙을 바꾸는 건 특성).
// 데모(12월 27일 테스트 버전)에는 기획서 유물 표에서 예시 6개만 넣어요.
// 보물방 상자를 열면 아직 없는 유물 중 하나가 무작위로 나와요.
import 'dart:math';

import 'lantern.dart';
import 'souls.dart';
import 'tuning.dart';

enum Relic {
  // 마지막 숫자는 수집가 올빼미에게 팔 때 받는 재예요.
  // 강한 유물은 나중에 값을 따로 정해요(사용자 결정 12/18). 데모는 모두 5개.
  thickWick('두꺼운 심지', '기름이 15% 느리게 닳아요', Tuning.relicSellPrice),
  bigOilCan('큰 기름통', '기름 최대치 +10', Tuning.relicSellPrice),
  pilgrimHeart('순례자의 심장', '영혼 최대 +1칸', Tuning.relicSellPrice),
  glassShade('유리 갓', '시야 +0.5칸', Tuning.relicSellPrice),
  lightBoots('가벼운 장화', '이동속도 +8%', Tuning.relicSellPrice),
  ashPouch('재를 모으는 주머니', '얻는 재 +20%', Tuning.relicSellPrice);

  final String koreanName;
  final String description;
  final int sellPrice; // 팔 때 받는 재
  const Relic(this.koreanName, this.description, this.sellPrice);

  /// 유물을 얻었을 때 등불·영혼·한 판 배율에 효과를 넣어요.
  void apply(Lantern lantern, Souls souls, RelicBoosts boosts) {
    switch (this) {
      case Relic.thickWick:
        lantern.drainScale *= 1 - Tuning.thickWickDrainCut;
      case Relic.bigOilCan:
        lantern.maxOil += Tuning.bigOilCanBonus;
        lantern.refill(Tuning.bigOilCanBonus);
      case Relic.pilgrimHeart:
        souls.max += Tuning.pilgrimHeartSouls;
        souls.heal(Tuning.pilgrimHeartSouls);
      case Relic.glassShade:
        lantern.visionBonus += Tuning.glassShadeVision;
      case Relic.lightBoots:
        boosts.moveScale *= 1 + Tuning.lightBootsSpeedUp;
      case Relic.ashPouch:
        boosts.ashScale *= 1 + Tuning.ashPouchBonus;
    }
  }

  /// 유물을 팔았을 때 [apply]로 넣은 효과를 되돌려요.
  /// 기름이나 영혼이 새 최대치보다 많으면 최대치까지 줄어요.
  void remove(Lantern lantern, Souls souls, RelicBoosts boosts) {
    switch (this) {
      case Relic.thickWick:
        lantern.drainScale /= 1 - Tuning.thickWickDrainCut;
      case Relic.bigOilCan:
        lantern.maxOil -= Tuning.bigOilCanBonus;
        if (lantern.oil > lantern.maxOil) lantern.oil = lantern.maxOil;
      case Relic.pilgrimHeart:
        souls.max -= Tuning.pilgrimHeartSouls;
        if (souls.current > souls.max) souls.current = souls.max;
      case Relic.glassShade:
        lantern.visionBonus -= Tuning.glassShadeVision;
      case Relic.lightBoots:
        boosts.moveScale /= 1 + Tuning.lightBootsSpeedUp;
      case Relic.ashPouch:
        boosts.ashScale /= 1 + Tuning.ashPouchBonus;
    }
  }

  /// 이미 가진 유물은 빼고 하나를 골라요. 다 가졌으면 null.
  static Relic? roll(Random rng, Set<Relic> owned) {
    final pool = Relic.values.where((r) => !owned.contains(r)).toList();
    if (pool.isEmpty) return null;
    return pool[rng.nextInt(pool.length)];
  }
}

/// 유물이 바꾸는 한 판 동안의 배율(등불·영혼 밖의 것).
/// 예) 가벼운 장화를 얻으면 moveScale이 1.08이 돼요.
class RelicBoosts {
  double moveScale = 1; // 이동속도 배율
  double ashScale = 1; // 얻는 재 배율
}
