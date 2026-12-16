import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/home/home_page.dart';
import 'package:hello_world/presentation/main/main_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('홈 화면이 뜨고, 빈 곳을 터치하면 메인 화면으로 가요', (tester) async {
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.home, routes: AppRoutes.table),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Home'), findsWidgets);

    // 글자가 없는 왼쪽 아래 구석을 눌러요.
    final area = find.byKey(const Key('home_touch_area'));
    await tester.tapAt(tester.getBottomLeft(area) + const Offset(10, -10));
    await tester.pumpAndSettle();
    expect(find.byType(MainPage), findsOneWidget);
  });
}
