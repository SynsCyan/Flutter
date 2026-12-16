import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/presentation/main/main_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('메인 화면이 뜨고, + 버튼을 누르면 숫자가 올라가요', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainPage()));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
  });
}
