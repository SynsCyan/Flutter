import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/presentation/intro/intro_screen.dart';

void main() {
  testWidgets('인트로 화면이 뜨고, 끝까지 재생돼도 문제없어요', (tester) async {
    await tester.pumpWidget(const WickApp());
    expect(find.byType(IntroScreen), findsOneWidget);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    // START를 눌러도 문제없는지 확인 (안내가 사라질 때까지 기다려요)
    await tester.tap(find.byType(IntroScreen));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
