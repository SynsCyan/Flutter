import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/domain/game/character.dart';
import 'package:hello_world/presentation/game/demo_end_panel.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('"데모 끝" 화면: 기록과 두 버튼이 보이고, 낮은 가로 화면에서도 넘치지 않아요', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final run = FloorRun.start(seed: 3, character: Character.cat)..kills = 9;
    var home = 0, retry = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Stack(children: [
          DemoEndPanel(run: run, onHome: () => home++, onRetry: () => retry++),
        ]),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('1층을 지켜 냈어요'), findsOneWidget);
    expect(find.text('실크 (하얀 샴고양이)'), findsOneWidget);
    expect(find.text('9마리'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('clear_home_button')));
    await tester.tap(find.byKey(const Key('clear_retry_button')));
    expect((home, retry), (1, 1));
    expect(tester.takeException(), isNull);
  });
}
