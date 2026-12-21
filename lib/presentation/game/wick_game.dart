// presentation 계층: Flame 게임 화면
//
// Flame이 1초에 약 60번 update(시간 흐르기)와 render(그리기)를 불러 줘요.
// 화면은 언제나 320×180으로 보이고, 휴대폰 크기에 맞춰 늘어나요.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../../application/game/floor_run.dart';
import '../../application/audio/sound_player.dart';
import '../../application/game/game_input.dart';
import '../../domain/game/tuning.dart';
import '../../infrastructure/game/wick_sprites.dart';
import 'palette.dart';
import 'world_painter.dart';

class WickGame extends FlameGame {
  final FloorRun run;
  final GameInput input;

  /// 버튼 모양(특수키 아이콘, 불꽃 버튼 회색)을 바꾸려고 화면에 알려 줘요.
  final ValueNotifier<int> frame = ValueNotifier(0);
  final ValueNotifier<RunPhase> phase;

  WickGame({required this.run, required this.input})
      : phase = ValueNotifier(run.phase),
        super(
          camera: CameraComponent.withFixedResolution(
            width: screenWidth,
            height: screenHeight,
          ),
        );

  @override
  Color backgroundColor() => WickColors.night;

  @override
  Future<void> onLoad() async {
    camera.viewport.add(_WorldView(run));
    // 그림(assets/sprites)은 뒤에서 읽어요. 다 읽기 전에는 색 네모로 그려요.
    unawaited(WickSprites.load().then((_) {}, onError: (_) {}));
  }

  @override
  void update(double dt) {
    super.update(dt);
    // 휴대폰이 잠깐 멈췄다가 돌아와도 한 번에 너무 많이 움직이지 않게 잘라요.
    run.update(math.min(dt, 1 / 30), input);
    _playSounds();
    // 화면을 짓는 중(build)에 알리면 Flutter가 싫어해서, 그때는 다음 프레임에 알려요.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _notify());
    } else {
      _notify();
    }
  }

  /// 게임 규칙이 쌓아 둔 소리를 틀어요(12/21). 한 프레임에 같은 소리는 한 번만 내요.
  void _playSounds() {
    final player = Sounds.current;
    if (run.sounds.isNotEmpty) {
      for (final sfx in run.sounds.toSet()) {
        player.play(sfx);
      }
      run.sounds.clear();
    }
    player.loop(run.phase == RunPhase.dead ? null : run.bgm);
  }

  bool _removed = false;

  void _notify() {
    if (_removed) return;
    frame.value++;
    if (phase.value != run.phase) phase.value = run.phase;
  }

  @override
  void onRemove() {
    _removed = true;
    frame.dispose();
    phase.dispose();
    super.onRemove();
  }
}

class _WorldView extends PositionComponent {
  final FloorRun run;
  _WorldView(this.run) : super(size: Vector2(screenWidth, screenHeight));

  @override
  void render(Canvas canvas) => WorldPainter.paint(canvas, run);
}
