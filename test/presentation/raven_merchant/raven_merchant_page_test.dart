import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/presentation/raven_merchant/raven_merchant_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('까마귀 상인 화면이 뜨고, 강화 목록은 준비 중이라고 보여요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: RavenMerchantPage()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('까마귀 상인'), findsOneWidget);
    expect(find.textContaining('준비 중'), findsOneWidget);
    expect(find.byKey(const Key('shop_close')), findsOneWidget);
  });
}
