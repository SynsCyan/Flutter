// domain 계층: 행운 계산 (치명타와 회피)
//
// 행운 1당 치명타 +3%(피해 2배), 회피 +2%(맞아도 영혼이 안 줄어요).
// 예) 행운 2 → 치명타 6%, 회피 4%. 행운 0이면 둘 다 안 일어나요.
import 'dart:math';

class Luck {
  Luck._();

  static double critChance(int luck) => luck <= 0 ? 0 : luck * 0.03;
  static double dodgeChance(int luck) => luck <= 0 ? 0 : luck * 0.02;

  /// 한 번 때릴 때의 피해. 치명타면 2배예요.
  static ({double damage, bool crit}) rollDamage(
      double base, int luck, Random rng) {
    final crit = rng.nextDouble() < critChance(luck);
    return (damage: crit ? base * 2 : base, crit: crit);
  }

  static bool rollDodge(int luck, Random rng) =>
      rng.nextDouble() < dodgeChance(luck);
}
