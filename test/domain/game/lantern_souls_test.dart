import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/lantern.dart';
import 'package:hello_world/domain/game/luck.dart';
import 'package:hello_world/domain/game/souls.dart';
import 'package:hello_world/domain/game/weapon.dart';

void main() {
  group('등불', () {
    test('1초에 기름 1씩 줄어요(12/19 후기로 0.5 → 1, 2배 빠르게)', () {
      final l = Lantern();
      l.tick(10);
      expect(l.oil, closeTo(90, 0.001));
    });

    test('기름에 따라 시야가 좁아져요', () {
      expect(Lantern(oil: 100).visionTiles, 6);
      expect(Lantern(oil: 50).visionTiles, 5);
      expect(Lantern(oil: 10).visionTiles, 3);
      expect(Lantern(oil: 0).visionTiles, 2);
    });

    test('기름 0이면 3초마다 공포 1스택, 5스택이면 영혼 피해 후 0으로', () {
      final l = Lantern(oil: 0);
      var damages = 0;
      for (var i = 0; i < 15 * 10; i++) {
        if (l.tick(0.1)) damages++;
      }
      expect(damages, 1);
      expect(l.fearStacks, 0);
      l.tick(3.05);
      expect(l.fearStacks, 1);
      l.refill(10);
      expect(l.fearStacks, 0, reason: '기름을 채우면 스택이 사라져요');
    });

    test('불꽃 던지기는 기름 1이 들어요', () {
      final l = Lantern(oil: 1);
      expect(l.spendForFlame(), isTrue);
      expect(l.spendForFlame(), isFalse);
    });
  });

  group('영혼', () {
    test('맞으면 1칸 줄고 1.5초 동안 무적(12/19 후기로 1초 → 1.5초)', () {
      final s = Souls(5);
      expect(s.takeHit(), isTrue);
      expect(s.takeHit(), isFalse);
      s.tick(1.2);
      expect(s.takeHit(), isFalse, reason: '1.2초는 아직 무적');
      s.tick(0.31);
      expect(s.takeHit(), isTrue);
      expect(s.current, 3);
    });

    test('마지막 1칸은 등불에 못 넣어요(타오르는 심지는 다음 버전)', () {
      final s = Souls(2);
      expect(s.feedLantern(), isTrue);
      expect(s.feedLantern(), isFalse);
      expect(s.current, 1);
    });
  });

  group('행운과 무기', () {
    test('행운 1 = 치명타 3%, 회피 2%, 행운 0이면 둘 다 없음', () {
      expect(Luck.critChance(1), closeTo(0.03, 1e-9));
      expect(Luck.dodgeChance(1), closeTo(0.02, 1e-9));
      expect(Luck.critChance(0), 0);
      final rng = Random(1);
      for (var i = 0; i < 100; i++) {
        expect(Luck.rollDodge(0, rng), isFalse);
      }
    });

    test('양손 무기는 불꽃 던지기를 못 써요(스태프만 예외)', () {
      expect(Weapon.oneHandSword.allowsFlameThrow, isTrue);
      expect(Weapon.twoHandSword.allowsFlameThrow, isFalse);
      expect(Weapon.staff.allowsFlameThrow, isFalse); // 12/23 스태프 버프 대신 막음
    });
  });
}
