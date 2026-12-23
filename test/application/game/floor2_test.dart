import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/altar.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/tuning.dart';
import 'package:hello_world/domain/game/weapon.dart';

import 'special_rooms_test.dart' as rooms;

/// 보스를 이기고 특성을 고른 뒤 계단 문 앞까지 가요.
void clearBossAndTakeStairs(FloorRun run) {
  rooms.goToRoom(run, RoomType.boss);
  run.boss!.hp = 0;
  run.update(1 / 60, GameInput());
  run.chooseTrait(run.altar!.offeredTraits.first);
  run.closeAltarMenu();
  run.player.pos = run.stairsPos! + const Vec(0, 6);
  for (var i = 0; i < 30 && run.floor == 1 && run.phase == RunPhase.playing; i++) {
    run.update(1 / 60, GameInput()..move = const Vec(0, -1));
  }
}

void main() {
  test('2층: 계단 문으로 내려가면 방 9개짜리 새 지도의 빈 시작 방에서 시작하고, 무기·유물·특성은 그대로예요', () {
    final run = FloorRun.start(seed: 11, character: Character.bear, lastFloor: 2);
    run.player.weapon = Weapon.greatAxe;
    final firstMap = run.map;
    clearBossAndTakeStairs(run);
    expect(run.phase, RunPhase.playing);
    expect(run.floor, 2);
    expect(identical(run.map, firstMap), isFalse);
    expect(run.map.floor, 2);
    expect(run.map.rooms.length, Tuning.roomsFor(2) + 1);
    expect(run.room.type, RoomType.start);
    expect(run.player.weapon, Weapon.greatAxe);
    expect(run.traits, hasLength(1));
    expect(run.altar, isNull);
    expect(run.guardReady, isTrue, reason: '곰 방패는 층마다 다시 생겨요');
    expect(run.texts.any((t) => t.text == '2층'), isTrue);
  });

  test('마지막 층의 계단 문은 끝(데모 끝 화면)이에요', () {
    final run = FloorRun.start(seed: 11);
    clearBossAndTakeStairs(run);
    expect(run.floor, 1);
    expect(run.phase, RunPhase.cleared);
    expect(Tuning.roomsFor(1), 8);
    expect(Tuning.roomsFor(5), 12);
    expect(Trait.values, isNotEmpty);
  });
}
