// domain 계층: 캐릭터와 스텟 5가지
//
// 스텟: 체력(영혼 칸), 공격력, 공격속도(공격 간격), 이동속도, 행운.
// 테스트 버전은 골든리트리버 한 종만 써요.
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
    CharacterStats(
      souls: 5,
      attack: 1,
      attackInterval: 0.4,
      moveTilesPerSecond: 4,
      luck: 1,
    ),
    startWeapon: Weapon.oneHandSword,
    weaponRoomOffer: Weapon.twoHandSword,
  );

  final String koreanName;
  final CharacterStats stats;
  final Weapon startWeapon;

  /// 모든 캐릭터로 클리어하기 전까지 무기방에 나오는 무기(시작 무기와 반대 손).
  final Weapon weaponRoomOffer;

  const Character(
    this.koreanName,
    this.stats, {
    required this.startWeapon,
    required this.weaponRoomOffer,
  });
}
