import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/infrastructure/game/prefs_ash_vault.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('게임 화면에 L자 버튼, 영혼·일시정지 버튼이 있어요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: GamePage(seed: 7, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    for (final k in ['attack_button', 'flame_button', 'special_button', 'soul_button', 'pause_button', 'joystick_area']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.text('회피'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsOneWidget);
    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsNothing);
  });

  testWidgets('메인에서 게임 시작을 누르면 바로 1층 게임이 열려요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final routes = Map.of(AppRoutes.table)
      ..[AppRoutes.game] = (_) => GamePage(seed: 3, vault: MemoryAshVault());
    await tester.pumpWidget(MaterialApp(initialRoute: AppRoutes.main, routes: routes));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('main_start_game_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(GamePage), findsOneWidget);
    expect(find.text('[성공]'), findsNothing);
  });
}
