import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/home/home_page.dart';
import 'package:hello_world/presentation/start_game/start_game_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('게임 시작 화면에서 [성공]을 누르면 홈으로 돌아가요', (tester) async {
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.startGame, routes: AppRoutes.table),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StartGamePage), findsOneWidget);
    expect(find.text('[성공]'), findsOneWidget);

    await tester.tap(find.text('[성공]'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(StartGamePage), findsNothing);
  });
}
