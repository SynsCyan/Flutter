import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/weapon.dart';
import 'package:hello_world/domain/game/weapon_info.dart';

void main() {
  test('무기 선택 화면: 시작 무기·무기방 무기·하나 더, 3개 중 고르고 [진행]하면 빈 시작 방에서 시작해요', () {
    final run = FloorRun.start(seed: 7, weaponSelect: true);
    expect(run.phase, RunPhase.weaponSelect);
    expect(run.pedestalWeapon, isNull, reason: '받침대 대신 화면에서 골라요');
    expect(run.weaponChoices, hasLength(3));
    expect(run.weaponChoices.take(2), [Weapon.oneHandSword, Weapon.twoHandSword]);
    expect(run.weaponChoices.toSet(), hasLength(3));
    // 고르는 동안은 시간이 멈춰요.
    final oil = run.lantern.oil;
    run.update(1, GameInput());
    expect(run.lantern.oil, oil);
    expect(run.chooseWeapon(run.weaponChoices[2]), isTrue);
    expect(run.player.weapon, run.weaponChoices[2]);
    expect(run.chooseWeapon(Weapon.values.firstWhere((w) => !run.weaponChoices.contains(w))), isFalse);
    run.startWithWeapon();
    expect(run.phase, RunPhase.playing);
    expect(run.room.type, RoomType.start);
    expect(run.chooseWeapon(run.weaponChoices[0]), isFalse, reason: '1층 안에서는 못 바꿔요');
  });

  test('무기 설명: 10종 모두 특징·장점·단점이 있고, 숫자 줄은 무기 값에서 만들어요', () {
    for (final w in Weapon.values) {
      final i = WeaponInfo.of(w);
      expect([i.feature, i.pro, i.con].every((t) => t.isNotEmpty), isTrue, reason: w.name);
    }
    expect(WeaponInfo.stats(Weapon.twoHandSword), '피해 ×1.5 · 거리 2칸 · 느림');
    for (final c in Character.values) {
      final run = FloorRun.start(seed: 3, character: c, weaponSelect: true);
      expect(run.weaponChoices.first, c.startWeapon);
      expect(run.player.weapon, c.startWeapon, reason: '처음엔 시작 무기를 들고 있어요');
    }
  });
}
