import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/infrastructure/game/prefs_ash_vault.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:hello_world/presentation/game/keyboard_controls.dart';
import 'package:material_ui/material_ui.dart';

KeyDownEvent down(LogicalKeyboardKey k) =>
    KeyDownEvent(physicalKey: PhysicalKeyboardKey.keyQ, logicalKey: k, timeStamp: Duration.zero);
KeyUpEvent up(LogicalKeyboardKey k) =>
    KeyUpEvent(physicalKey: PhysicalKeyboardKey.keyQ, logicalKey: k, timeStamp: Duration.zero);

void main() {
  test('화살표 키로 움직이고, 두 개를 같이 누르면 대각선이에요', () {
    final kb = KeyboardControls();
    final input = GameInput();
    kb.handle(down(LogicalKeyboardKey.arrowRight), input, onPause: () {});
    expect(kb.move.x, closeTo(1, 1e-9));
    kb.handle(down(LogicalKeyboardKey.arrowDown), input, onPause: () {});
    expect(kb.move.x, closeTo(0.7071, 1e-3));
    expect(kb.move.y, closeTo(0.7071, 1e-3));
    kb.handle(up(LogicalKeyboardKey.arrowRight), input, onPause: () {});
    kb.handle(up(LogicalKeyboardKey.arrowDown), input, onPause: () {});
    expect(kb.move.length, 0);
  });

  test('D는 누르는 동안 공격, S는 랜턴 공격, A는 특수키, Esc는 일시정지예요', () {
    final kb = KeyboardControls();
    final input = GameInput();
    var paused = 0;
    kb.handle(down(LogicalKeyboardKey.keyD), input, onPause: () => paused++);
    expect(input.attackHeld, isTrue);
    kb.handle(up(LogicalKeyboardKey.keyD), input, onPause: () => paused++);
    expect(input.attackHeld, isFalse);

    kb.handle(down(LogicalKeyboardKey.keyS), input, onPause: () => paused++);
    expect(input.takeFlame(), isTrue);
    kb.handle(down(LogicalKeyboardKey.keyA), input, onPause: () => paused++);
    expect(input.takeSpecial(), isTrue);
    kb.handle(down(LogicalKeyboardKey.escape), input, onPause: () => paused++);
    expect(paused, 1);
  });

  test('예전 키(WASD 이동, J·K·L)는 이제 쓰지 않아요', () {
    final kb = KeyboardControls();
    final input = GameInput();
    for (final k in [LogicalKeyboardKey.keyW, LogicalKeyboardKey.keyJ, LogicalKeyboardKey.keyK, LogicalKeyboardKey.keyL]) {
      expect(kb.handle(down(k), input, onPause: () {}), isFalse);
    }
    expect(kb.move.length, 0);
    expect(input.attackHeld, isFalse);
    expect(input.takeFlame(), isFalse);
    expect(input.takeSpecial(), isFalse);
  });

  testWidgets('게임 화면에서 오른쪽 화살표를 누르면 리트리버가 오른쪽으로 가요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: GamePage(seed: 7, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('weapon_start_button'))); // 무기 선택 화면 → 1층(12/23)
    await tester.pump(const Duration(milliseconds: 100));
    final state = tester.state(find.byType(GamePage)) as dynamic;
    final startX = state.run.player.pos.x as double;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(state.run.player.pos.x as double, greaterThan(startX + 4));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsOneWidget);
    expect(find.byKey(const Key('keyboard_help')), findsOneWidget);
  });

  testWidgets('일시정지 후 계속하기를 눌러도 키보드로 계속 움직여요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: GamePage(seed: 7, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('weapon_start_button'))); // 무기 선택 화면 → 1층(12/23)
    await tester.pump(const Duration(milliseconds: 100));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump(const Duration(milliseconds: 50));
    final state = tester.state(find.byType(GamePage)) as dynamic;
    final startX = state.run.player.pos.x as double;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(state.run.player.pos.x as double, greaterThan(startX + 4));
  });
}
