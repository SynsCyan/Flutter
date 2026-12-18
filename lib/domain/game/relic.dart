// domain 계층: 유물
//
// 유물은 숫자를 조금씩 바꾸는 물건이에요(규칙을 바꾸는 건 특성).
// 데모(12월 27일 테스트 버전)에는 기획서 유물 표에서 예시 3개만 넣어요.
// 보물방 상자를 열면 아직 없는 유물 중 하나가 무작위로 나와요.
import 'dart:math';

import 'lantern.dart';
import 'souls.dart';
import 'tuning.dart';

enum Relic {
  thickWick('두꺼운 심지', '기름이 15% 느리게 닳아요'),
  bigOilCan('큰 기름통', '기름 최대치 +10'),
  pilgrimHeart('순례자의 심장', '영혼 최대 +1칸');

  final String koreanName;
  final String description;
  const Relic(this.koreanName, this.description);

  /// 유물을 얻었을 때 등불과 영혼에 효과를 넣어요.
  void apply(Lantern lantern, Souls souls) {
    switch (this) {
      case Relic.thickWick:
        lantern.drainScale *= 1 - Tuning.thickWickDrainCut;
      case Relic.bigOilCan:
        lantern.maxOil += Tuning.bigOilCanBonus;
        lantern.refill(Tuning.bigOilCanBonus);
      case Relic.pilgrimHeart:
        souls.max += Tuning.pilgrimHeartSouls;
        souls.heal(Tuning.pilgrimHeartSouls);
    }
  }

  /// 이미 가진 유물은 빼고 하나를 골라요. 다 가졌으면 null.
  static Relic? roll(Random rng, Set<Relic> owned) {
    final pool = Relic.values.where((r) => !owned.contains(r)).toList();
    if (pool.isEmpty) return null;
    return pool[rng.nextInt(pool.length)];
  }
}
