// 게임 규칙이 일이 생길 때 알맞은 소리를 쌓는지 봐요(12/21 소리 넣기).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/audio/sound_player.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/audio/sound.dart';
import 'package:hello_world/domain/game/enemy.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';

import '../game/floor_run_test.dart' show walkThroughDoor;
import '../game/special_rooms_test.dart' show goToRoom;

void main() {
  test('한손검 베기: 휘두르는 소리와 맞는 소리', () {
    final run = FloorRun.start(seed: 7);
    run.player.pos = run.layout.center + const Vec(-16, 16);
    run.player.facing = const Vec(1, 0);
    run.enemies.add(Enemy(EnemyKind.waxBlob, run.player.pos + const Vec(18, 0)));
    run.update(1 / 60, GameInput()..attackHeld = true);
    expect(run.sounds, containsAll([Sfx.swing, Sfx.hit]));
  });

  test('옆걸음·불꽃 던지기·영혼 넣기 소리', () {
    final run = FloorRun.start(seed: 7);
    run.player.pos = run.layout.center + const Vec(0, 16);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.sounds, contains(Sfx.dodge));
    run.sounds.clear();
    run.update(1 / 60, GameInput()..pressFlame());
    expect(run.sounds, contains(Sfx.lanternThrow));
    run.sounds.clear();
    run.lantern.oil = 40;
    final hold = GameInput()..soulHeld = true;
    for (var i = 0; i < 62; i++) {
      run.update(1 / 60, hold);
    }
    expect(run.sounds, contains(Sfx.ignite));
  });

  test('적을 다 잡으면 쓰러지는 소리와 문 열리는 소리', () {
    final run = FloorRun.start(seed: 7);
    walkThroughDoor(run, run.room.doors.first); // 무기방(지도 밖) → 빈 시작 방
    expect(run.room.type, RoomType.start);
    // 빈 시작 방에서 적이 있는 옆방(묘지 방)으로 가요.
    walkThroughDoor(run, run.room.doors.firstWhere((d) => run.map.neighbor(run.room, d)!.type == RoomType.graveyard));
    expect(run.bgm, Bgm.dungeon);
    expect(run.enemies, isNotEmpty);
    run.sounds.clear();
    for (final e in run.enemies) {
      e.hp = 0;
    }
    run.update(1 / 60, GameInput());
    expect(run.sounds, containsAll([Sfx.enemyDie, Sfx.doorsOpen]));
  });

  test('맞으면 아픈 소리, 기름이 0이라 공포가 오면 공포 소리', () {
    final run = FloorRun.start(seed: 7);
    run.enemies.add(Enemy(EnemyKind.sootRat, run.player.pos));
    for (var i = 0; i < 300 && !run.sounds.contains(Sfx.playerHurt); i++) {
      run.update(1 / 60, GameInput());
    }
    expect(run.sounds, contains(Sfx.playerHurt));

    final dark = FloorRun.start(seed: 7);
    dark.lantern.oil = 0;
    for (var i = 0; i < 15 * 60 + 5; i++) {
      dark.update(1 / 60, GameInput());
    }
    expect(dark.sounds, contains(Sfx.fearTick));
  });

  test('보스방 배경음은 보스가 살아 있을 때만 보스 곡', () {
    final run = FloorRun.start(seed: 7);
    expect(run.room.type, isNot(RoomType.boss));
    expect(run.bgm, Bgm.dungeon);
  });

  test('조용한 재생기: 끄면 아무것도 쌓지 않아요', () {
    final p = SilentSoundPlayer();
    p.play(Sfx.hit);
    p.muted = true;
    p.play(Sfx.swing);
    p.loop(Bgm.title);
    expect(p.played, [Sfx.hit]);
    expect(p.current, Bgm.title);
  });

  test('효과음·배경음 파일이 모두 있어요(장면마다 여러 곡)', () {
    for (final s in Sfx.values) {
      for (final p in s.paths) {
        expect(File('assets/audio/$p').existsSync(), isTrue, reason: p);
      }
    }
    for (final b in Bgm.values) {
      expect(b.variants, greaterThanOrEqualTo(1), reason: '$b');
      for (final p in b.paths) {
        expect(File('assets/audio/$p').existsSync(), isTrue, reason: p);
      }
    }
    expect(Bgm.dungeon.variants, 4);
  });

  test('올빼미 상점·보물방에서는 그 방 곡이 나와요', () {
    for (final (type, want) in [(RoomType.owlShop, Bgm.shop), (RoomType.treasure, Bgm.treasure)]) {
      final run = FloorRun.start(seed: 5);
      goToRoom(run, type);
      expect(run.bgm, want, reason: '$type');
    }
  });
}
