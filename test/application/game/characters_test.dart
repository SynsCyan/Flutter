// 캐릭터 4종(12/22 시안님 "나머지 캐릭터 작업")
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/domain/game/enemy.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/tuning.dart';
import 'package:hello_world/domain/game/weapon.dart';

void main() {
  test('기획서 표대로 시작 무기와 무기방 무기, 체력이 달라요', () {
    expect(Character.fox.startWeapon, Weapon.staff);
    expect(Character.fox.weaponRoomOffer, Weapon.whip);
    expect(Character.cat.startWeapon, Weapon.dagger);
    expect(Character.cat.weaponRoomOffer, Weapon.bow);
    expect(Character.bear.startWeapon, Weapon.oneHandHammer);
    expect(Character.bear.weaponRoomOffer, Weapon.greatAxe);
    for (final c in Character.values) {
      final run = FloorRun.start(seed: 3, character: c);
      expect(run.player.weapon, c.startWeapon);
      expect(run.pedestalWeapon, c.weaponRoomOffer);
      expect(run.souls.max, c.stats.souls);
    }
  });

  test('여우 스태프는 불꽃을 쏘고 한 발에 기름 1이 들어요', () {
    final run = FloorRun.start(seed: 3, character: Character.fox);
    run.enemies.add(Enemy(EnemyKind.sootRat, run.player.pos + const Vec(40, 0)));
    final before = run.lantern.oil;
    run.update(1 / 60, GameInput()..attackHeld = true);
    expect(run.projectiles, isNotEmpty);
    expect(run.lantern.oil, closeTo(before - Tuning.flameOilCost, 0.05));
  });

  test('고양이는 회피 키로 2칸, 다른 캐릭터는 1칸 움직여요', () {
    double dodge(Character c) {
      final run = FloorRun.start(seed: 3, character: c);
      final start = run.player.pos;
      run.sidestep(const Vec(1, 0));
      for (var i = 0; i < 20; i++) {
        run.update(1 / 60, GameInput());
      }
      return (run.player.pos - start).length / tileSize;
    }

    expect(dodge(Character.cat), greaterThan(1.6));
    expect(dodge(Character.retriever), lessThan(1.3));
  });

  test('곰은 층마다 처음 맞는 공격 한 번을 막아요', () {
    final run = FloorRun.start(seed: 7, character: Character.bear);
    expect(run.guardReady, isTrue);
    run.enemies.add(Enemy(EnemyKind.sootRat, run.player.pos));
    for (var i = 0; i < 300 && run.guardReady; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.guardReady, isFalse);
    expect(run.souls.current, run.souls.max);
  });

  test('활은 화살을 쏘고 사거리는 4칸이에요', () {
    final run = FloorRun.start(seed: 3, character: Character.cat);
    run.player.weapon = Weapon.bow;
    run.enemies.add(Enemy(EnemyKind.sootRat, run.player.pos + const Vec(40, 0)));
    run.update(1 / 60, GameInput()..attackHeld = true);
    expect(run.projectiles, isNotEmpty);
    expect(run.projectiles.first.arrow, isTrue);
    expect(run.projectiles.first.travelLeft, lessThanOrEqualTo(4 * tileSize));
  });

  test('엠버 스태프: 맞은 적 둘레 1칸 적에게 0.7 피해, 랜턴 불꽃은 못 던져요', () {
    final run = FloorRun.start(seed: 3, character: Character.fox);
    expect(run.flameAvailable, isFalse);
    final a = Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(40, 0));
    final b = Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(52, 0));
    final far = Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(40, 40));
    run.enemies.addAll([a, b, far]);
    run.player.facing = const Vec(1, 0);
    run.update(1 / 60, GameInput()..attackHeld = true);
    for (var i = 0; i < 30 && run.projectiles.isNotEmpty; i++) {
      run.update(1 / 60, GameInput());
    }
    expect(a.hp, lessThanOrEqualTo(EnemyKind.waxBlob.hp - 1.0 + 1e-6));
    expect(b.hp, lessThan(EnemyKind.waxBlob.hp));
    expect(far.hp, EnemyKind.waxBlob.hp);
  });

  test('고양이 단검 한 번이면 그을음 쥐(체력 1)를 잡아요', () {
    final run = FloorRun.start(seed: 3, character: Character.cat);
    expect(run.attackDamage, greaterThanOrEqualTo(EnemyKind.sootRat.hp));
  });
}
