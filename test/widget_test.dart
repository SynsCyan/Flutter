import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:hello_world/presentation/intro/intro_screen.dart';
import 'package:hello_world/presentation/main/lobby_hotspots.dart';
import 'package:hello_world/presentation/main/lobby_painter.dart';
import 'package:hello_world/presentation/main/main_page.dart';
import 'package:material_ui/material_ui.dart';

/// 인트로는 계속 움직여서 pumpAndSettle 대신 시간을 정해 기다려요.
Future<void> wait(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// 인트로 화면을 눌러 연출을 건너뛰고, 한 번 더 눌러 시작해서 문이 열려 로비로 갈 때까지 기다려요.
Future<void> pressStart(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('intro_touch_area')));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(find.byKey(const Key('intro_touch_area')));
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await wait(tester);
}

void main() {
  testWidgets('인트로 화면은 누르기 전까지 그대로 있어요', (tester) async {
    await tester.pumpWidget(const WickApp());
    expect(find.byType(IntroScreen), findsOneWidget);
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('START를 누르면 메인(로비) 화면으로 가고, 인트로는 닫혀요', (tester) async {
    await tester.pumpWidget(const WickApp());
    await pressStart(tester);
    expect(find.byType(MainPage), findsOneWidget);
    expect(find.byType(IntroScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('전체 동선: 인트로 → 메인 → 철문 → 1층 → 일시정지 → 메인', (tester) async {
    await tester.pumpWidget(const WickApp());
    await pressStart(tester);
    expect(find.byType(MainPage), findsOneWidget);

    // 가운데 철문을 두 번 눌러요(한 번은 고르기, 한 번은 입장).
    final box = find.byKey(const Key('lobby_touch_area'));
    final l = LobbyLayout(tester.getSize(box));
    final gate = LobbyGate.center;
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(l.toScreen(gate));
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(GamePage), findsOneWidget);
    // 무기 선택 화면(12/23)에서 [진행]
    expect(find.byKey(const Key('weapon_select_title')), findsOneWidget);
    await tester.tap(find.byKey(const Key('weapon_start_button')));
    await tester.pump(const Duration(milliseconds: 100));

    // 게임은 계속 움직여서 pumpAndSettle 대신 pump를 써요.
    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('홈으로'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(MainPage), findsOneWidget);
    expect(find.byType(GamePage), findsNothing);
    // 메인만 남아서 뒤로 갈 화면이 없어요.
    expect(find.byType(BackButton), findsNothing);
  });
}
