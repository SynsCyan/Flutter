// domain 계층: 캐릭터와 스텟 5가지
//
// 스텟: 체력(영혼 칸), 공격력, 공격속도(공격 간격), 이동속도, 행운.
// 12/22 시안님 "나머지 캐릭터 작업 시작하자": 기획서 표대로 여우·고양이·곰도 넣어요.
// 수치는 기획서의 예시 값이에요(테스트하면서 확정).
import 'weapon.dart';

class CharacterStats {
  final int souls; // 체력 = 영혼 칸 수
  final double attack; // 공격력
  final double attackInterval; // 초. 작을수록 빨라요
  final double moveTilesPerSecond; // 이동속도
  final int luck; // 행운

  const CharacterStats({
    required this.souls,
    required this.attack,
    required this.attackInterval,
    required this.moveTilesPerSecond,
    required this.luck,
  });
}

enum Character {
  retriever(
    '골든리트리버',
    'lumen',
    '루멘',
    CharacterStats(souls: 5, attack: 1, attackInterval: 0.4, moveTilesPerSecond: 4, luck: 1),
    startWeapon: Weapon.oneHandSword,
    weaponRoomOffer: Weapon.twoHandSword,
  ),

  /// 엠버: 마법사. 스태프(랜턴 지팡이)로 불꽃을 쏴요(한 발에 기름 1).
  fox(
    '붉은 여우',
    'ember',
    '엠버',
    CharacterStats(souls: 4, attack: 1, attackInterval: 0.5, moveTilesPerSecond: 4, luck: 2),
    startWeapon: Weapon.staff,
    weaponRoomOffer: Weapon.whip,
  ),

  /// 실크: 도적. 회피 키가 옆걸음 대신 2칸 구르기예요.
  /// 12/23 시안님 "고양이 공격을 버프": 공격력 1 → 1.5. 단검(×0.7)으로 한 번에 1.05라 쥐를 한 방에 잡아요.
  cat(
    '하얀 샴고양이',
    'silk',
    '실크',
    CharacterStats(souls: 3, attack: 1.5, attackInterval: 0.3, moveTilesPerSecond: 4.8, luck: 3),
    startWeapon: Weapon.dagger,
    weaponRoomOffer: Weapon.bow,
    dodgeTiles: 2,
  ),

  /// 베른: 중갑전사. 층마다 처음 맞는 공격 한 번을 막아요.
  bear(
    '흑곰',
    'bern',
    '베른',
    CharacterStats(souls: 7, attack: 2, attackInterval: 0.6, moveTilesPerSecond: 3.4, luck: 0),
    startWeapon: Weapon.oneHandHammer,
    weaponRoomOffer: Weapon.greatAxe,
    blocksFirstHit: true,
  );

  final String koreanName;

  /// 캐릭터 이름(12/20 시안님 결정): 루멘·엠버·실크·베른
  final String heroName;

  /// 그림 이름(layer_<이름>_<자세>.png)
  final String spriteName;
  final CharacterStats stats;
  final Weapon startWeapon;

  /// 모든 캐릭터로 클리어하기 전까지 무기방에 나오는 무기(시작 무기와 반대 손).
  final Weapon weaponRoomOffer;

  /// 회피 키를 누르면 움직이는 거리(칸). 고양이만 2칸 구르기예요.
  final double dodgeTiles;

  /// 층마다 처음 맞는 공격 한 번을 막는지(곰)
  final bool blocksFirstHit;

  const Character(
    this.koreanName,
    this.spriteName,
    this.heroName,
    this.stats, {
    required this.startWeapon,
    required this.weaponRoomOffer,
    this.dodgeTiles = 1,
    this.blocksFirstHit = false,
  });

  /// 회피가 구르기인지(고양이)
  bool get rolls => dodgeTiles > 1;
}
