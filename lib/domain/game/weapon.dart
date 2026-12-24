// domain 계층: 무기 10종의 기본 정보
//
// 피해는 공격력에 곱하고(낮음 ×0.7, 보통 ×1, 높음 ×1.5),
// 속도는 공격 간격에 곱해요(빠름 ×0.75, 보통 ×1, 느림 ×1.4).
// 예) 리트리버(공격력 1, 0.4초)가 양손검을 들면 0.56초마다 1.5 피해.
//
// 테스트 버전에서 실제로 휘두르는 모양이 있는 무기는 한손검과 양손검이에요.
// 나머지는 다음 버전에서 공격 모양을 넣어요.

enum Hand { one, two }

enum Weapon {
  oneHandSword('한손검', Hand.one, 1.0, 1.0, reachTiles: 1.5, arcDegrees: 180, knockback: 4),
  // 12/23: 단검이 너무 짧고 좁아서 거리 1.0 → 1.2칸, 폭 60 → 90도로 넓혔어요(고양이 버프).
  dagger('단검', Hand.one, 0.7, 0.75, reachTiles: 1.2, arcDegrees: 90, knockback: 2),
  oneHandHammer('한손 망치', Hand.one, 1.5, 1.4, reachTiles: 1.3, arcDegrees: 360, knockback: 10),
  whip('채찍', Hand.one, 0.7, 1.0, reachTiles: 2.0, arcDegrees: 120, knockback: 3),
  scythe('낫', Hand.one, 1.0, 1.4, reachTiles: 1.2, arcDegrees: 360, knockback: 4),
  twoHandSword('양손검', Hand.two, 1.5, 1.4, reachTiles: 2.0, arcDegrees: 220, knockback: 12),
  // 12/23 시안님 "사거리는 좀 줄이자": 6칸 → 4칸
  // 12/24 시안님 "활공격이 너무 강력하다": 피해 ×0.7 → ×0.55, 쏘는 간격 ×1.0 → ×1.25(느림).
  // 멀리서 자동으로 겨눠 쏘는 게 강해서, 초당 피해를 약 37% 줄였어요.
  bow('활', Hand.two, 0.55, 1.25, reachTiles: 4.0, arcDegrees: 0, knockback: 2),
  // 12/23 시안님 "엠버 스태프 공격은 버프": 피해 ×0.7 → ×1.0, 맞은 적 둘레 1칸에 0.7 피해(floor_run).
  staff('스태프', Hand.two, 1.0, 1.0, reachTiles: 6.0, arcDegrees: 0, knockback: 2),
  greatAxe('큰 도끼', Hand.two, 1.5, 1.4, reachTiles: 1.8, arcDegrees: 160, knockback: 12),
  spear('창', Hand.two, 1.0, 1.0, reachTiles: 2.0, arcDegrees: 30, knockback: 6);

  final String koreanName;
  final Hand hand;
  final double damageMultiplier;
  final double intervalMultiplier;
  final double reachTiles; // 휘두르는 거리(칸)
  final double arcDegrees; // 휘두르는 부채꼴 각도(360이면 한 바퀴)
  final double knockback; // 적을 밀어내는 거리(픽셀)

  const Weapon(
    this.koreanName,
    this.hand,
    this.damageMultiplier,
    this.intervalMultiplier, {
    required this.reachTiles,
    required this.arcDegrees,
    required this.knockback,
  });

  bool get isTwoHanded => hand == Hand.two;

  /// 랜턴 불꽃 던지기를 쓸 수 있는지.
  /// 양손 무기는 두 손이 무기를 쥐어서 못 써요. 스태프(랜턴 지팡이)만 예외예요.
  /// 랜턴 불꽃 던지기를 쓸 수 있는지. 양손 무기는 못 써요.
  /// 12/23: 스태프도 막았어요(시안님 "대신 랜턴공격은 안되로", 스태프 버프의 대가).
  bool get allowsFlameThrow => !isTwoHanded;
}
