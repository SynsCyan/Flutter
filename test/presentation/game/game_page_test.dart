import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/owl_figurine.dart';
import 'package:hello_world/domain/game/relic.dart';
import 'package:hello_world/infrastructure/game/prefs_ash_vault.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/special_rooms_test.dart' as rooms;

void main() {
  testWidgets('게임 화면에 L자 버튼, 영혼·일시정지 버튼이 있어요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: GamePage(seed: 7, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    for (final k in ['attack_button', 'flame_button', 'special_button', 'soul_button', 'pause_button', 'joystick_area']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.text('회피'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsOneWidget);
    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsNothing);
  });

  testWidgets('메인에서 게임 시작을 누르면 바로 1층 게임이 열려요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final routes = Map.of(AppRoutes.table)
      ..[AppRoutes.game] = (_) => GamePage(seed: 3, vault: MemoryAshVault());
    await tester.pumpWidget(MaterialApp(initialRoute: AppRoutes.main, routes: routes));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('main_start_game_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(GamePage), findsOneWidget);
    expect(find.text('[성공]'), findsNothing);
  });

  testWidgets('올빼미 상점 창에서 유물 팔기 버튼을 누르면 재 +5, 유물이 사라져요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final run = FloorRun.start(seed: 3);
    run.relics.add(Relic.glassShade);
    Relic.glassShade.apply(run.lantern, run.souls, run.boosts);
    rooms.goToRoom(run, RoomType.owlShop);
    run.player.pos = run.owlPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    expect(run.phase, RunPhase.shopMenu);

    await tester.pumpWidget(MaterialApp(home: GamePage(initialRun: run, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    final ash = run.ashCarried;
    expect(find.byKey(const Key('sell_glassShade')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('sell_glassShade')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sell_glassShade')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(run.ashCarried, ash + 5);
    expect(run.relics, isEmpty);
    expect(run.lantern.visionBonus, closeTo(0, 1e-9));
    expect(find.byKey(const Key('sell_glassShade')), findsNothing);
  });

  testWidgets('올빼미 상점 카운터 피규어를 누르면 올빼미가 대사를 해요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final run = FloorRun.start(seed: 3);
    rooms.goToRoom(run, RoomType.owlShop);
    run.player.pos = run.owlPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());

    await tester.pumpWidget(MaterialApp(home: GamePage(initialRun: run, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('올빼미 상인'), findsOneWidget);
    expect(find.text('우는 양초'), findsOneWidget);
    expect(find.text('얼굴 있는 랜턴'), findsOneWidget);
    await tester.tap(find.byKey(const Key('figurine_weepingCandle')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining(OwlFigurine.notForSale), findsOneWidget);
    await tester.tap(find.byKey(const Key('figurine_weepingCandle')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining(run.owlLine!), findsOneWidget);
    expect(OwlFigurine.weepingCandle.ownLines, contains(run.owlLine));
  });
}
