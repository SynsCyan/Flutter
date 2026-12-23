import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/game/floor_run.dart';
import 'package:hello_world/application/game/game_input.dart';
import 'package:hello_world/domain/game/altar.dart';
import 'package:hello_world/domain/game/floor_map.dart';
import 'package:hello_world/domain/game/geometry.dart';
import 'package:hello_world/domain/game/owl_figurine.dart';
import 'package:hello_world/domain/game/relic.dart';
import 'package:hello_world/domain/game/special_rooms.dart';
import 'package:hello_world/infrastructure/game/prefs_ash_vault.dart';
import 'package:hello_world/presentation/app_routes.dart';
import 'package:hello_world/presentation/game/game_page.dart';
import 'package:hello_world/presentation/game/hud_panels.dart';
import 'package:hello_world/presentation/game/touch_controls.dart';
import 'package:hello_world/presentation/main/lobby_hotspots.dart';
import 'package:hello_world/presentation/main/lobby_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/special_rooms_test.dart' as rooms;

void main() {
  testWidgets('게임 화면 양옆 판: 버튼·조이스틱, 불꽃 체력·기름·무기, 스텟·유물 칸이 있어요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: GamePage(seed: 7, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('weapon_start_button'))); // 무기 선택 화면 → 1층(12/23)
    await tester.pump(const Duration(milliseconds: 100));
    for (final k in ['attack_button', 'lantern_button', 'special_button', 'pause_button', 'joystick_area']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.text('구르기'), findsOneWidget);
    for (final k in ['hud_souls', 'hud_oil', 'hud_weapon', 'hud_stats']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.text('유물'), findsOneWidget);
    // 양옆 판 사이에 게임 화면이 16:9로 들어가고, 버튼은 모두 오른쪽 판 안에 있어요.
    final attack = tester.getCenter(find.byKey(const Key('attack_button')));
    expect(attack.dx, greaterThan(800 - 800 * 0.12));

    await tester.tap(find.byKey(const Key('pause_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsOneWidget);
    await tester.tap(find.byKey(const Key('resume_button')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('일시정지'), findsNothing);
  });

  testWidgets('메인(로비)에서 철문을 두 번 누르면 1층 게임이 열려요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final routes = Map.of(AppRoutes.table)
      ..[AppRoutes.game] = (_) => GamePage(seed: 3, vault: MemoryAshVault());
    await tester.pumpWidget(MaterialApp(initialRoute: AppRoutes.main, routes: routes));
    await tester.pump(const Duration(milliseconds: 300));
    final box = find.byKey(const Key('lobby_touch_area'));
    final l = LobbyLayout(tester.getSize(box));
    final gate = LobbyGate.center;
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(l.toScreen(gate));
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(GamePage), findsOneWidget);
    expect(find.text('[성공]'), findsNothing);
  });

  testWidgets('올빼미 상점 [팔기] 탭에서 유물을 골라 팔면 재 +5, 유물이 사라져요', (tester) async {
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
    await tester.tap(find.byKey(const Key('shop_tab_1'))); // [팔기] 탭
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('sell_glassShade')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sell_glassShade'))); // 고르기
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('shop_buy'))); // [팔기] 버튼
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

  test('마지막 불꽃 한 칸에만 쉴드 고리가 보여요', () {
    expect(SoulSlots.shieldIndex(1), 0);
    expect(SoulSlots.shieldIndex(2), isNull);
    expect(SoulSlots.shieldIndex(0), isNull);
  });

  test('화면 배치: 갤럭시 S21 가로(2400×1080 / 2.625)에서 게임 화면은 16:9, 판은 화면의 12% 이상', () {
    final l = HudLayout(const Size(2400 / 2.625, 1080 / 2.625));
    expect(l.game.width / l.game.height, closeTo(16 / 9, 0.01));
    expect(l.panel, greaterThanOrEqualTo(l.screen.width * 0.12 - 0.01));
    expect(l.right.contains(l.attackCenter), isTrue);
    expect(l.left.contains(l.stickCenter), isTrue);
  });

  testWidgets('랜턴 버튼: 짧게 누르면 불꽃 던지기, 길게 누르면 기름 채우기(불꽃은 안 나가요)', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final input = GameInput();
    final run = FloorRun.start(seed: 7);
    final frame = ValueNotifier(0);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TouchControls(input: input, run: run, frame: frame, onPause: () {})),
    ));
    final lantern = find.byKey(const Key('lantern_button'));

    await tester.tap(lantern);
    expect(input.takeFlame(), isTrue);
    expect(input.soulHeld, isFalse);

    final g = await tester.startGesture(tester.getCenter(lantern));
    await tester.pump(const Duration(milliseconds: 100));
    expect(input.soulHeld, isTrue);
    await tester.pump(const Duration(milliseconds: 400));
    await g.up();
    expect(input.takeFlame(), isFalse);
    expect(input.soulHeld, isFalse);
  });

  testWidgets('고른 보스 특성은 오른쪽 칸에 "2층부터 적용"으로 보여요(12/19)', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final run = FloorRun.start(seed: 7);
    run.traits.add(Trait.lastFlame);
    await tester.pumpWidget(MaterialApp(home: GamePage(initialRun: run, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('hud_traits')), findsOneWidget);
    expect(find.text('· ${Trait.lastFlame.koreanName}'), findsOneWidget);
    expect(find.text('2층부터 적용'), findsOneWidget);
  });

  testWidgets('올빼미 상점 [사기] 탭: 기름을 고르고 [사기]를 누르면 재가 줄고 기름이 차요', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final run = FloorRun.start(seed: 3);
    rooms.goToRoom(run, RoomType.owlShop);
    run.player.pos = run.owlPos! + const Vec(0, 14);
    run.update(1 / 60, GameInput()..pressSpecial());
    run.ashCarried = 20;
    run.lantern.oil = 10;

    await tester.pumpWidget(MaterialApp(home: GamePage(initialRun: run, vault: MemoryAshVault())));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('shop_oil'))); // 첫 칸은 이미 골라져 있어서 바로 사요
    await tester.pump(const Duration(milliseconds: 50));
    expect(run.ashCarried, 20 - ShopItem.oil.price);
    expect(run.lantern.oil, greaterThan(10));
    await tester.tap(find.byKey(const Key('shop_close')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(run.phase, RunPhase.playing);
  });
}

