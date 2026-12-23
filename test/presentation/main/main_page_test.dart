import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/setting/setting_service.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:hello_world/presentation/intro/intro_screen.dart';
import 'package:hello_world/presentation/main/lobby_hotspots.dart';
import 'package:hello_world/presentation/main/lobby_painter.dart';
import 'package:hello_world/presentation/main/main_page.dart';
import 'package:hello_world/presentation/raven_merchant/raven_merchant_page.dart';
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

/// 캐릭터 그림의 가운데
Offset center(String id) => id == 'gate' ? LobbyGate.center : lobbySprite(id).rect.center;

void main() {
  testWidgets('캐릭터를 한 번 누르면 정보 카드가 뜨고, 빈 곳을 누르면 사라져요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('fox'));
    expect(find.byKey(const Key('lobby_card')), findsOneWidget);
    expect(find.text('엠버'), findsOneWidget);
    expect(find.text('화염 마법사'), findsOneWidget);
    await tapArt(tester, const Offset(640, 60));
    expect(find.byKey(const Key('lobby_card')), findsNothing);
  });

  testWidgets('엠버를 두 번 누르면 "다음 업데이트에서 만나요" 안내가 떠요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('fox'));
    await tapArt(tester, center('fox'));
    expect(find.byKey(const Key('lobby_toast')), findsOneWidget);
    await wait(tester, 3000);
    expect(find.byKey(const Key('lobby_toast')), findsNothing);
  });

  testWidgets('오닉스(까마귀)를 누르고 "상점 열기"를 누르면 까마귀 상인으로 가고, 닫기를 누르면 메인으로 와요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('raven'));
    expect(find.text('오닉스'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lobby_action')));
    await wait(tester);
    expect(find.byType(RavenMerchantPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop_close'))); // 닫기(X)
    await wait(tester);
    expect(find.byType(MainPage), findsOneWidget);
  });

  testWidgets('톱니바퀴를 누르면 그 자리에 환경 설정 창이 뜨고, 연출을 끄면 로비 안개·반딧불이가 멈춰요', (tester) async {
    SettingService.current = SettingService();
    addTearDown(() => SettingService.current = SettingService());
    await openMain(tester);
    await tapArt(tester, lobbySettingButton.center);
    expect(find.byKey(const Key('settings_panel')), findsOneWidget);
    expect(find.byType(MainPage), findsOneWidget, reason: '다른 화면으로 가지 않아요');
    await tester.tap(find.descendant(of: find.byKey(const Key('settings_ambience')), matching: find.byType(GestureDetector)));
    await wait(tester, 100);
    expect(SettingService.current.value.ambience, isFalse);
    final painter = tester.widget<CustomPaint>(find.descendant(
        of: find.byKey(const Key('lobby_touch_area')), matching: find.byType(CustomPaint))).painter as LobbyPainter;
    expect(painter.ambience, isFalse);
    // 로비 소리 단추와 설정 창 [소리]는 같은 값이에요.
    await tapArt(tester, lobbySoundButton.center);
    expect(SettingService.current.value.soundOn, isFalse);
    await tester.tap(find.byKey(const Key('settings_close')));
    await wait(tester, 100);
    expect(find.byKey(const Key('settings_panel')), findsNothing);
  });

  testWidgets('집 그림을 누르면 인트로로 가요', (tester) async {
    await openMain(tester);
    await tapArt(tester, lobbyHomeButton.center);
    await wait(tester);
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(find.byType(MainPage), findsNothing);
  });

  testWidgets('철문을 한 번 누르면 살짝 열리고, 한 번 더 누르면 1층 게임으로 들어가요', (tester) async {
    await openMain(tester);
    await tapArt(tester, center('gate'));
    expect(find.text('문 활짝 열고 게임 시작 ▶'), findsOneWidget);
    await tapArt(tester, center('gate'));
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(GamePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
