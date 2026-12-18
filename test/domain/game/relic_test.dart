// 유물: 데모 예시 3개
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
    Relic.thickWick.apply(wick, Souls(5));
    plain.tick(10);
    wick.tick(10);
    expect(Tuning.oilMax - plain.oil, closeTo(Tuning.oilDrainPerSecond * 10, 0.001));
    expect(Tuning.oilMax - wick.oil, closeTo(Tuning.oilDrainPerSecond * 10 * 0.85, 0.001));
  });

  test('큰 기름통: 최대치 +10, 그만큼 채워 줘요', () {
    final l = Lantern();
    Relic.bigOilCan.apply(l, Souls(5));
    expect(l.maxOil, Tuning.oilMax + 10);
    expect(l.oil, Tuning.oilMax + 10);
    expect(l.isFull, isTrue);
    l.oil = 20;
    l.fill();
    expect(l.oil, 110);
  });

  test('순례자의 심장: 영혼 최대 +1칸, 1칸 채워 줘요', () {
    final s = Souls(5)..loseOne();
    Relic.pilgrimHeart.apply(Lantern(), s);
    expect(s.max, 6);
    expect(s.current, 5);
  });

  test('이미 가진 유물은 다시 안 나와요', () {
    final rng = Random(1);
    final owned = <Relic>{};
    for (var i = 0; i < 3; i++) {
      final r = Relic.roll(rng, owned);
      expect(r, isNotNull);
      expect(owned.add(r!), isTrue);
    }
    expect(Relic.roll(rng, owned), isNull);
  });
}
