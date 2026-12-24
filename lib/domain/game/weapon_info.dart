// domain 계층: 무기 선택 화면(12/23 시안님 스케치)에 보여 줄 무기 설명과, 무기방에서 고를 수 있는 무기
//
// 무기마다 한 줄 특징, 장점, 단점을 적어 둬요. 숫자(피해·거리·속도)는 Weapon 값에서 바로 만들어요.
// 고를 수 있는 무기 3개(기본값): 캐릭터 시작 무기 · 무기방 무기(반대 손) · 나머지 중 하나(층 씨앗으로 골라요).
import 'dart:math';

import 'character.dart';
import 'weapon.dart';

class WeaponInfo {
  const WeaponInfo(this.feature, this.pro, this.con);
  final String feature;
  final String pro;
  final String con;

  static WeaponInfo of(Weapon w) => switch (w) {
        Weapon.oneHandSword => const WeaponInfo('앞쪽 반원을 베어요.', '빠르고 고르게 쓰기 좋아요.', '특별한 힘은 없어요.'),
        Weapon.dagger => const WeaponInfo('앞을 아주 빠르게 찔러요.', '가장 빨라요.', '짧고 한 번 피해가 약해요.'),
        Weapon.oneHandHammer => const WeaponInfo('몸 둘레를 한 바퀴 내려쳐요.', '세고 적을 멀리 밀어내요.', '느려요.'),
        Weapon.whip => const WeaponInfo('2칸 앞까지 휘둘러요.', '멀리서 칠 수 있어요.', '피해가 약해요.'),
        Weapon.scythe => const WeaponInfo('몸 둘레를 한 바퀴 베어요.', '둘러싸여도 한 번에 쳐요.', '느리고 짧아요.'),
        Weapon.twoHandSword => const WeaponInfo('넓게 크게 베어요.', '세고 넓어요.', '느리고 랜턴 불꽃을 못 던져요.'),
        Weapon.bow => const WeaponInfo('4칸 앞까지 화살을 쏴요.', '멀리서 안전하게 쳐요.', '약하고 느리게 쏘고, 랜턴 불꽃을 못 던져요.'),
        Weapon.staff => const WeaponInfo('6칸 불꽃을 쏘고, 맞은 적 둘레도 태워요.', '가장 멀리 닿고 여럿을 쳐요.', '쏠 때마다 기름이 들고 랜턴 불꽃을 못 던져요.'),
        Weapon.greatAxe => const WeaponInfo('앞을 넓게 내려찍어요.', '세고 적을 멀리 밀어내요.', '느리고 랜턴 불꽃을 못 던져요.'),
        Weapon.spear => const WeaponInfo('2칸 앞을 곧게 찔러요.', '멀리서 정확히 찔러요.', '좁고 랜턴 불꽃을 못 던져요.'),
      };

  /// 예: 피해 ×1.5 · 거리 2칸 · 느림
  static String stats(Weapon w) {
    final speed = w.intervalMultiplier < 1 ? '빠름' : (w.intervalMultiplier > 1 ? '느림' : '보통');
    String n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return '피해 ×${n(w.damageMultiplier)} · 거리 ${n(w.reachTiles)}칸 · $speed';
  }

  /// 무기방에서 고를 수 있는 무기 3개. 첫째가 처음에 골라져 있어요.
  static List<Weapon> choicesFor(Character c, Random rng) {
    final rest = Weapon.values.where((w) => w != c.startWeapon && w != c.weaponRoomOffer).toList();
    return [c.startWeapon, c.weaponRoomOffer, rest[rng.nextInt(rest.length)]];
  }
}
