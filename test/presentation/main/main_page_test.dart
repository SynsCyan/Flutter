import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/chat/chat_page.dart';
import 'package:hello_world/presentation/home/home_page.dart';
import 'package:hello_world/presentation/main/main_page.dart';
import 'package:hello_world/presentation/raven_merchant/raven_merchant_page.dart';
import 'package:hello_world/presentation/setting/setting_page.dart';
import 'package:hello_world/presentation/start_game/start_game_page.dart';
import 'package:material_ui/material_ui.dart';

/// 홈 → 메인 순서로 연 상태에서 시작해요. (실제 앱과 같은 순서)
Future<void> openMain(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(initialRoute: AppRoutes.home, routes: AppRoutes.table),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('home_touch_area')));
  await tester.pumpAndSettle();
  expect(find.byType(MainPage), findsOneWidget);
}

void main() {
  testWidgets('메인 화면에 버튼 5개가 모두 있어요', (tester) async {
    await openMain(tester);
    for (final label in ['홈', '채팅', '설정', '까마귀 상인', '게임 시작']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  final cases = <String, Type>{
    'main_chat_button': ChatPage,
    'main_setting_button': SettingPage,
    'main_raven_merchant_button': RavenMerchantPage,
    'main_start_game_button': StartGamePage,
  };
  cases.forEach((key, page) {
    testWidgets('$key를 누르면 $page로 가고, 뒤로 가면 메인으로 와요', (tester) async {
      await openMain(tester);
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MainPage), findsOneWidget);
    });
  });

  testWidgets('홈 버튼을 누르면 홈 화면으로 가요', (tester) async {
    await openMain(tester);
    await tester.tap(find.byKey(const Key('main_home_button')));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(MainPage), findsNothing);
  });
}
