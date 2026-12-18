// 올빼미 상점 카운터 피규어 2개(우는 양초, 얼굴 있는 랜턴)
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/domain/game/owl_figurine.dart';

void main() {
  test('처음 누르면 두 피규어 모두 "이건 비매품이야."', () {
    for (final f in OwlFigurine.values) {
      expect(f.pickLine(Random(1), firstTime: true), OwlFigurine.notForSale);
    }
  });

  test('그 뒤로는 공통 대사를 포함한 목록에서 고르고, 같은 말을 연달아 하지 않아요', () {
    for (final f in OwlFigurine.values) {
      expect(f.lines, hasLength(4));
      expect(f.lines.first, OwlFigurine.notForSale);
      final rng = Random(7);
      final seen = <String>{};
      var last = OwlFigurine.notForSale;
      for (var i = 0; i < 200; i++) {
        final line = f.pickLine(rng, firstTime: false, last: last);
        expect(f.lines, contains(line));
        expect(line, isNot(last));
        seen.add(line);
        last = line;
      }
      expect(seen, f.lines.toSet(), reason: '${f.name}: 모든 대사가 나와야 해요');
    }
  });
}
