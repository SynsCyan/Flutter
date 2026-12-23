// presentation 계층: 1층 게임 화면 (테스트 버전)
//
// Flame 게임 화면 위에 터치 버튼, 미니맵, 제단 창, 올빼미 상점 창, 죽음·클리어 창을 겹쳐 그려요.
// 동선: 메인 [게임 시작] → 이 화면(1층 무기방) → … → 계단 → "데모 끝" 안내 화면 → 홈
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../application/game/game_input.dart';
import '../../domain/game/altar.dart';
import '../../domain/game/character.dart';
import '../../domain/game/owl_figurine.dart';
import '../../domain/game/tuning.dart';
import '../../domain/game/special_rooms.dart';
import '../../infrastructure/game/prefs_ash_vault.dart';
import '../app_routes.dart';
import '../setting/settings_panel.dart';
import 'demo_end_panel.dart';
import 'figurine_painter.dart';
import 'keyboard_controls.dart';
import 'hud_panels.dart';
import '../shop/shop_screen.dart';
import 'palette.dart';
import 'touch_controls.dart';
import 'weapon_select_panel.dart';
import 'wick_game.dart';

class GamePage extends StatefulWidget {
  /// 같은 숫자를 넣으면 같은 지도가 나와요. 비워 두면 매번 달라요.
  final int? seed;
  final AshVault? vault;

  /// 테스트나 화면 캡처에서 미리 준비한 판을 넣을 때만 써요.
  final FloorRun? initialRun;

  /// 로비에서 고른 캐릭터. 없으면 루멘(골든 리트리버)이에요.
  final Character? character;

  const GamePage({super.key, this.seed, this.vault, this.initialRun, this.character});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late AshVault _vault;
  late FloorRun _run;

  /// 테스트에서 지금 판의 상태를 보려고 써요.
  FloorRun get run => _run;
  late GameInput _input;
  late WickGame _game;
  bool _paused = false;

  /// 멈춤 창에서 연 환경 설정 창(12/23)
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    _vault = widget.vault ?? PrefsAshVault();
    _newRun(widget.seed, prepared: widget.initialRun);
  }

  void _newRun(int? seed, {FloorRun? prepared}) {
    _input = GameInput();
    _run = prepared ??
        FloorRun.start(
          seed: seed ?? Random().nextInt(1 << 30),
          character: widget.character ?? Character.retriever,
          onAshOffered: (n) => _vault.add(n),
          weaponSelect: true,
          lastFloor: Tuning.playableFloors,
        );
    _game = WickGame(run: _run, input: _input);
    _game.phase.addListener(() {
      _input.clear();
      if (mounted) setState(() {});
    });
    _paused = false;
  }

  void _togglePause() {
    setState(() {
      _paused = !_paused;
      _settingsOpen = false;
      _input.clear();
      _paused ? _game.pauseEngine() : _game.resumeEngine();
    });
  }

  void _restart() => setState(() => _newRun(null));

  @override
  Widget build(BuildContext context) {
    final phase = _run.phase;
    return Scaffold(
      backgroundColor: WickColors.night,
      body: LayoutBuilder(builder: (context, box) {
        final hud = HudLayout(Size(box.maxWidth, box.maxHeight));
        return Stack(children: [
        // 양옆 판 바탕, 가운데 게임 화면(방 하나 = 화면 하나)
        Positioned.fill(child: HudPanelBackground(layout: hud)),
        Positioned.fromRect(rect: hud.game, child: GameWidget(game: _game, autofocus: false)),
        if (phase == RunPhase.playing) ...[
          Positioned.fromRect(
            rect: Rect.fromLTRB(0, 0, hud.panel, hud.leftInfoBottom),
            child: IgnorePointer(child: LeftHudPanel(run: _run, frame: _game.frame, layout: hud)),
          ),
          Positioned.fromRect(
            rect: Rect.fromLTRB(hud.right.left, 0, hud.right.right, hud.rightInfoBottom),
            child: IgnorePointer(child: RightHudPanel(run: _run, frame: _game.frame, layout: hud)),
          ),
        ],
        if (phase == RunPhase.playing && !_paused)
          Positioned.fill(
            child: TouchControls(
              input: _input,
              run: _run,
              frame: _game.frame,
              onPause: _togglePause,
            ),
          ),
        if (_paused)
          _Panel(
            title: '일시정지',
            children: [
              FilledButton(key: const Key('resume_button'), onPressed: _togglePause, child: const Text('계속하기')),
              const SizedBox(height: 8),
              OutlinedButton(
                  key: const Key('pause_settings_button'),
                  onPressed: () => setState(() => _settingsOpen = true),
                  child: const Text('환경 설정')),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => AppRoutes.goHome(context), child: const Text('홈으로')),
              const SizedBox(height: 12),
              const Text(KeyboardControls.help,
                  key: Key('keyboard_help'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: WickColors.text, fontSize: 11)),
            ],
          ),
        if (_paused && _settingsOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _settingsOpen = false),
              child: ColoredBox(
                color: const Color(0x66000000),
                child: Center(
                  child: GestureDetector(
                    onTap: () {}, // 창 안을 눌러도 닫히지 않게
                    child: SettingsPanel(onClose: () => setState(() => _settingsOpen = false)),
                  ),
                ),
              ),
            ),
          ),
        if (phase == RunPhase.weaponSelect)
          Positioned.fill(
            child: WeaponSelectPanel(
              run: _run,
              onChanged: () => setState(() {}),
              onStart: () {
                _run.startWithWeapon();
                _game.phase.value = _run.phase;
                setState(() {});
              },
            ),
          ),
        if (phase == RunPhase.altarMenu)
          _AltarPanel(run: _run, onChanged: () => setState(() {}), onClose: () {
            _run.closeAltarMenu();
            setState(() {});
          }),
        if (phase == RunPhase.shopMenu)
          _ShopPanel(run: _run, onChanged: () => setState(() {}), onClose: () {
            _run.closeShop();
            setState(() {});
          }),
        if (phase == RunPhase.dead)
          _Panel(
            title: '등불이 꺼졌어요',
            message: _run.ashLostOnDeath > 0
                ? '들고 있던 재 ${_run.ashLostOnDeath}개를 잃었어요.'
                : '다시 도전해 봐요.',
            children: [
              FilledButton(key: const Key('retry_button'), onPressed: _restart, child: const Text('다시 하기')),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => AppRoutes.goHome(context), child: const Text('홈으로')),
            ],
          ),
        if (phase == RunPhase.cleared)
          DemoEndPanel(run: _run, onHome: () => AppRoutes.goHome(context), onRetry: _restart),
        ]);
      }),
    );
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final String? message;
  final List<Widget> children;
  const _Panel({required this.title, this.message, required this.children});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xB0000000),
        child: Center(
          child: Container(
            width: 440, // 상점 칸이 늘어서 넓혔어요(12/19). 줄이 덜 바뀌어 창이 낮아져요.
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF151A2C),
              border: Border.all(color: WickColors.oil, width: 2),
            ),
            // 가로 화면이 낮은 휴대폰에서도 창이 잘리지 않게 넘치면 위아래로 밀어서 봐요.
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 24),
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: const TextStyle(color: WickColors.text, fontSize: 20, fontWeight: FontWeight.bold)),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: WickColors.text, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              ...children,
            ])),
          ),
        ),
      ),
    );
  }
}

/// 올빼미 상점 창(12/20 잼민이 상점 화면): 들고 있는 재로 기름이나 영혼 조각, 유물을 사요.
/// 올빼미는 수집가라서, [팔기] 탭에서 가진 유물을 유물마다 정한 값(데모는 재 5개)에 팔 수도 있어요.
/// 방 바닥에는 리트리버가 서 있고, 카운터 피규어 2개를 누르면 올빼미가 한마디 해요.
class _ShopPanel extends StatelessWidget {
  final FloorRun run;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  const _ShopPanel({required this.run, required this.onChanged, required this.onClose});

  void _act(bool Function() action) {
    action();
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final relic = run.shopRelic;
    final buy = <ShopEntry>[
      for (final item in ShopItem.values)
        ShopEntry(
          key: Key('shop_${item.name}'),
          icon: item == ShopItem.oil ? 'item_oil' : 'item_orb',
          name: item == ShopItem.oil ? item.koreanName : '영혼 조각',
          description: item == ShopItem.oil ? '등불에 기름을 채워요.' : '꺼진 영혼 불꽃 한 칸을 다시 켜요.',
          price: '${item.price}',
          blocked: run.canBuy(item)
              ? null
              : run.ashCarried < item.price
                  ? '재가 모자라요'
                  : (item == ShopItem.oil ? '기름이 가득해요' : '영혼이 가득해요'),
          onBuy: () => _act(() => run.buy(item)),
        ),
      if (relic != null)
        ShopEntry(
          key: const Key('buy_relic'),
          icon: 'assets/sprites/relic_${relic.name}.png',
          name: '유물: ${relic.koreanName}',
          description: relic.description,
          price: '${Tuning.shopRelicPrice}',
          sold: run.shopRelicSold,
          blocked: run.canBuyShopRelic || run.shopRelicSold
              ? null
              : (run.relics.contains(relic) ? '이미 가진 유물이에요' : '재가 모자라요'),
          onBuy: () => _act(run.buyShopRelic),
        ),
    ];
    final sell = <ShopEntry>[
      for (final r in run.relics.toList())
        ShopEntry(
          key: Key('sell_${r.name}'),
          icon: 'assets/sprites/relic_${r.name}.png',
          name: r.koreanName,
          description: '${r.description} · 팔면 효과가 사라져요.',
          price: '+${r.sellPrice}',
          onBuy: () => _act(() => run.sellRelic(r)),
        ),
    ];
    return Positioned.fill(
      child: ShopScreen(
        merchant: ShopMerchant.owl,
        accent: ShopAccent.gold,
        merchantName: '올빼미 상인',
        line: run.owlLine ?? '재를 가져왔나? 빛을 나눠 주지.',
        thanksLine: '좋은 거래였네. 빛이 함께하길.',
        currencyIcon: 'icon_ash',
        currencyText: '${run.ashCarried}',
        onClose: onClose,
        tabs: [
          ShopTab(label: '사기', entries: buy),
          ShopTab(label: '팔기', entries: sell, actionLabel: '팔기', emptyText: '팔 유물이 없어요.\n수집가 올빼미는 유물을 사들여요.'),
        ],
        floor: [
          // 방 바닥 가운데에 선 리트리버
          Positioned(
            left: 914,
            top: 574,
            width: 96,
            height: 108,
            child: Image.asset('assets/sprites/hero_down_0.png', fit: BoxFit.fill, filterQuality: FilterQuality.none),
          ),
          for (final (i, f) in OwlFigurine.values.indexed) _figurine(f, i == 0 ? 700 : 1130),
        ],
      ),
    );
  }

  Widget _figurine(OwlFigurine figurine, double x) {
    return Positioned(
      left: x,
      top: 566,
      width: 150,
      height: 150,
      child: GestureDetector(
        key: Key('figurine_${figurine.name}'),
        onTap: () {
          run.tapFigurine(figurine);
          onChanged();
        },
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 70,
            height: 80,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xCC2A2420),
              border: Border.all(color: const Color(0xFF8A6A3A), width: 3),
            ),
            child: CustomPaint(painter: FigurinePainter(figurine)),
          ),
          const SizedBox(height: 6),
          Text(figurine.koreanName,
              style: const TextStyle(fontFamily: 'Roboto', color: Color(0xFFE8D9B0), fontSize: 18)),
        ]),
      ),
    );
  }
}

/// 등불 제단 창: 보상 하나, 특성 하나, 재 바치기.
class _AltarPanel extends StatelessWidget {
  final FloorRun run;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  const _AltarPanel({required this.run, required this.onChanged, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final a = run.altar!;
    const label = TextStyle(color: WickColors.oil, fontSize: 12, fontWeight: FontWeight.bold);
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xB0000000),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              width: 460,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF151A2C),
                border: Border.all(color: WickColors.oil, width: 2),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('등불 제단', textAlign: TextAlign.center,
                    style: TextStyle(color: WickColors.text, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                const Text('보상 하나 고르기', style: label),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(child: _choice(
                    key: const Key('altar_oil'),
                    text: '기름 가득',
                    picked: a.rewardTaken == AltarReward.fullOil,
                    onTap: a.canTakeReward ? () => run.takeAltarReward(AltarReward.fullOil) : null,
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _choice(
                    key: const Key('altar_soul'),
                    text: '영혼 1칸 회복',
                    picked: a.rewardTaken == AltarReward.soul,
                    onTap: a.canTakeReward && run.souls.current < run.souls.max
                        ? () => run.takeAltarReward(AltarReward.soul)
                        : null,
                  )),
                ]),
                const SizedBox(height: 10),
                const Text('특성 고르기 (고르면 계단이 열려요 · 효과는 2층부터)', style: label),
                const SizedBox(height: 4),
                Row(children: [
                  for (final t in a.offeredTraits) ...[
                    Expanded(child: _choice(
                      key: Key('trait_${t.name}'),
                      text: '${t.koreanName}\n${t.description}',
                      picked: a.traitChosen == t,
                      onTap: a.canChooseTrait ? () => run.chooseTrait(t) : null,
                    )),
                    if (t != a.offeredTraits.last) const SizedBox(width: 8),
                  ],
                ]),
                const SizedBox(height: 10),
                Text('재 바치기 (들고 있는 재 ${run.ashCarried}개, 바친 재 ${a.ashOffered}개)', style: label),
                const SizedBox(height: 4),
                _choice(
                  key: const Key('altar_ash'),
                  text: '들고 있는 재 모두 바치기',
                  picked: false,
                  onTap: run.ashCarried > 0 ? () => run.offerAsh() : null,
                ),
                const SizedBox(height: 12),
                FilledButton(key: const Key('altar_close'), onPressed: onClose, child: const Text('닫기')),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _choice({required Key key, required String text, required bool picked, VoidCallback? onTap}) {
    final on = onTap != null;
    return GestureDetector(
      key: key,
      onTap: on
          ? () {
              onTap();
              onChanged();
            }
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: picked ? const Color(0xFF5A3A14) : (on ? const Color(0xFF242B45) : const Color(0xFF1A1E2E)),
          border: Border.all(color: picked ? WickColors.oil : const Color(0xFF3A4566)),
        ),
        child: Text(text, textAlign: TextAlign.center,
            style: TextStyle(color: on || picked ? WickColors.text : const Color(0xFF6B6F80), fontSize: 12)),
      ),
    );
  }
}
