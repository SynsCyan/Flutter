// 다섯째 테스트 후기(12/20): 재단·상자·받침대 위로 걸어 다녔어요 → 못 지나가게 막아요.
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';

import 'special_rooms_test.dart' show goToRoom;

/// [dir] 쪽으로 [seconds]초 걸어요.
void walk(FloorRun run, Vec dir, double seconds) {
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    run.update(1 / 60, GameInput()..move = dir);
  }
}

void main() {
  test('보스를 쓰러뜨린 뒤 나온 재단은 옆에서도 위에서도 못 지나가요', () {
    final run = FloorRun.start(seed: 11);
    goToRoom(run, RoomType.boss);
    for (final e in run.enemies) {
      e.hp = 0;
    }
    run.update(1 / 60, GameInput());
    final a = run.altarPos!;
    run.enemies.clear();

    run.player.pos = a + const Vec(-40, 0);
    walk(run, const Vec(1, 0), 2);
    expect(run.player.pos.x, lessThan(a.x - 11), reason: '왼쪽에서 오른쪽으로 못 지나가요');

    run.player.pos = a + const Vec(0, -40);
    walk(run, const Vec(0, 1), 2);
    expect(run.player.pos.y, lessThan(a.y - 3), reason: '위에서 아래로 못 지나가요');
  });

  test('보물방 상자 칸도 못 지나가요', () {
    final run = FloorRun.start(seed: 5);
    goToRoom(run, RoomType.treasure);
    final c = run.chestPos!;
    run.player.pos = c + const Vec(0, -40);
    walk(run, const Vec(0, 1), 2);
    expect(run.player.pos.y, lessThan(c.y - 8));
  });
}
