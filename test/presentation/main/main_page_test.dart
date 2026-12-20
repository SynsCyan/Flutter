import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:hello_world/presentation/intro/intro_screen.dart';
import 'package:hello_world/presentation/main/lobby_hotspots.dart';
import 'package:hello_world/presentation/main/lobby_painter.dart';
import 'package:hello_world/presentation/main/main_page.dart';
import 'package:hello_world/presentation/raven_merchant/raven_merchant_page.dart';
import 'package:hello_world/presentation/setting/setting_page.dart';
import 'package:material_ui/material_ui.dart';

/// 메인(로비)은 불꽃이 계속 움직여서 pumpAndSettle 대신 시간을 정해 기다려요.
Future<void> wait(WidgetTester tester, [int ms = 600]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
}

Future<void> openMain(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(initialRoute: AppRoutes.main, routes: AppRoutes.table));
  await wait(tester);
  expect(find.byType(MainPage), findsOneWidget);
}

/// 그림 좌표(1280x720)의 한 점을 눌러요.
Future<void> tapArt(WidgetTester tester, Offset art) async {
  final box = find.byKey(const Key('lobby_touch_area'));
  final l = LobbyLayout(tester.getSize(box));
  await tester.tapAt(tester.getTopLeft(box) + l.toScreen(art));
  await wait(tester, 100);
}

/// 누를 곳의 가운데(모양 꼭짓점 평균)
Offset center(String id) {
  final pts = lobbyHotspots.firstWhere((h) => h.id == id).pxPoly;
  var sum = Offset.zero;
  for (final p in pts) {
    sum += p;
  }
  return sum / pts.length.toDouble();
}

void main() {
  testWidgets('한 번 누르면 이름표가 뜨고, 빈 곳을 누르면 사라져요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('fox'));
    expect(find.byKey(const Key('lobby_label_fox')), findsOneWidget);
    expect(find.text('붉은 여우 · 화염 마법사'), findsOneWidget);
    await tapArt(tester, const Offset(640, 60));
    expect(find.byKey(const Key('lobby_label_fox')), findsNothing);
  });

  testWidgets('여우를 두 번 누르면 "곧 만나요" 안내가 떠요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('fox'));
    await tapArt(tester, center('fox'));
    expect(find.byKey(const Key('lobby_toast')), findsOneWidget);
    await wait(tester, 3000);
    expect(find.byKey(const Key('lobby_toast')), findsNothing);
  });

  testWidgets('까마귀를 두 번 누르면 까마귀 상인으로 가고, 닫기를 누르면 메인으로 와요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('raven'));
    await tapArt(tester, center('raven'));
    await wait(tester);
    expect(find.byType(RavenMerchantPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop_close'))); // 닫기(X)
    await wait(tester);
    expect(find.byType(MainPage), findsOneWidget);
  });

  testWidgets('톱니바퀴를 누르면 설정으로 가요', (tester) async {
    await openMain(tester);
    await tapArt(tester, lobbySettingButton.center);
    await wait(tester);
    expect(find.byType(SettingPage), findsOneWidget);
  });

  testWidgets('집 그림을 누르면 인트로로 가요', (tester) async {
    await openMain(tester);
    await tapArt(tester, lobbyHomeButton.center);
    await wait(tester);
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(find.byType(MainPage), findsNothing);
  });

  testWidgets('가운데 철문을 두 번 누르면 문이 열리고 1층 게임으로 들어가요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('gate'));
    await tapArt(tester, center('gate'));
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(GamePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
