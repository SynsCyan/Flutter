// 유물: 데모 예시 6개
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/lantern.dart';
import 'package:hello_world/domain/game/relic.dart';
import 'package:hello_world/domain/game/souls.dart';
import 'package:hello_world/domain/game/tuning.dart';

void main() {
  test('두꺼운 심지: 기름이 15% 느리게 닳아요', () {
    final plain = Lantern();
    final wick = Lantern();
    Relic.thickWick.apply(wick, Souls(5), RelicBoosts());
    plain.tick(10);
    wick.tick(10);
    expect(Tuning.oilMax - plain.oil, closeTo(Tuning.oilDrainPerSecond * 10, 0.001));
    expect(Tuning.oilMax - wick.oil, closeTo(Tuning.oilDrainPerSecond * 10 * 0.85, 0.001));
  });

  test('큰 기름통: 최대치 +10, 그만큼 채워 줘요', () {
    final l = Lantern();
    Relic.bigOilCan.apply(l, Souls(5), RelicBoosts());
    expect(l.maxOil, Tuning.oilMax + 10);
    expect(l.oil, Tuning.oilMax + 10);
    expect(l.isFull, isTrue);
    l.oil = 20;
    l.fill();
    expect(l.oil, 110);
  });

  test('순례자의 심장: 영혼 최대 +1칸, 1칸 채워 줘요', () {
    final s = Souls(5)..loseOne();
    Relic.pilgrimHeart.apply(Lantern(), s, RelicBoosts());
    expect(s.max, 6);
    expect(s.current, 5);
  });

  test('유리 갓: 기름 양과 상관없이 시야 +0.5칸', () {
    final l = Lantern();
    Relic.glassShade.apply(l, Souls(5), RelicBoosts());
    expect(l.visionTiles, 6.5);
    l.oil = 0;
    expect(l.visionTiles, 2.5);
  });

  test('가벼운 장화: 이동속도 배율 1.08', () {
    final b = RelicBoosts();
    Relic.lightBoots.apply(Lantern(), Souls(5), b);
    expect(b.moveScale, closeTo(1.08, 1e-9));
    expect(b.ashScale, 1);
  });

  test('재를 모으는 주머니: 얻는 재 배율 1.2', () {
    final b = RelicBoosts();
    Relic.ashPouch.apply(Lantern(), Souls(5), b);
    expect(b.ashScale, closeTo(1.2, 1e-9));
  });

  test('유물을 팔면(remove) 얻기 전 숫자로 돌아가요', () {
    for (final r in Relic.values) {
      final l = Lantern();
      final s = Souls(5);
      final b = RelicBoosts();
      r.apply(l, s, b);
      r.remove(l, s, b);
      expect(l.maxOil, Tuning.oilMax, reason: r.name);
      expect(l.oil, Tuning.oilMax, reason: r.name);
      expect(l.drainScale, closeTo(1, 1e-9), reason: r.name);
      expect(l.visionBonus, closeTo(0, 1e-9), reason: r.name);
      expect(s.max, 5, reason: r.name);
      expect(s.current, 5, reason: r.name);
      expect(b.moveScale, closeTo(1, 1e-9), reason: r.name);
      expect(b.ashScale, closeTo(1, 1e-9), reason: r.name);
    }
  });

  test('데모 유물 판매 값은 모두 재 5개', () {
    for (final r in Relic.values) {
      expect(r.sellPrice, 5, reason: r.name);
    }
  });

  test('이미 가진 유물은 다시 안 나와요', () {
    final rng = Random(1);
    final owned = <Relic>{};
    for (var i = 0; i < Relic.values.length; i++) {
      final r = Relic.roll(rng, owned);
      expect(r, isNotNull);
      expect(owned.add(r!), isTrue);
    }
    expect(Relic.roll(rng, owned), isNull);
  });
}
