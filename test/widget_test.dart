import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/main.dart';
import 'package:hello_world/presentation/intro/intro_painter.dart';
import 'package:hello_world/presentation/intro/intro_screen.dart';
import 'package:hello_world/presentation/start_game/start_game_page.dart';

void main() {
  testWidgets('인트로 화면이 뜨고, 끝까지 재생돼도 문제없어요', (tester) async {
    await tester.pumpWidget(const WickApp());
    expect(find.byType(IntroScreen), findsOneWidget);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('START를 누르면 게임 시작 화면으로 가고, 뒤로 오면 인트로가 보여요', (tester) async {
    await tester.pumpWidget(const WickApp());
    await tester.tap(find.byType(IntroScreen)); // 연출 건너뛰기
    await tester.pump();
    expect(find.byType(StartGamePage), findsNothing);

    final layout = IntroLayout(tester.getSize(find.byType(IntroScreen)));
    await tester.tapAt(
      layout.offset + TitlePlacement.startButton.center * layout.scale,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StartGamePage), findsOneWidget);

    // 인트로는 계속 움직여서 pumpAndSettle 대신 시간을 정해 기다려요.
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StartGamePage), findsNothing);
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
