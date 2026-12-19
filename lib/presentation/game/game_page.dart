// presentation 계층: 1층 게임 화면 (테스트 버전)
//
// Flame 게임 화면 위에 터치 버튼, 미니맵, 제단 창, 올빼미 상점 창, 죽음·클리어 창을 겹쳐 그려요.
// 동선: 메인 [게임 시작] → 이 화면(1층 무기방) → … → 계단 → 클리어 창 → 홈
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../application/game/game_input.dart';
import '../../domain/game/altar.dart';
import '../../domain/game/owl_figurine.dart';
import '../../domain/game/relic.dart';
import '../../domain/game/tuning.dart';
import '../../domain/game/special_rooms.dart';
import '../../infrastructure/game/prefs_ash_vault.dart';
import '../app_routes.dart';
import 'figurine_painter.dart';
import 'keyboard_controls.dart';
import 'hud_panels.dart';
import 'palette.dart';
import 'touch_controls.dart';
import 'wick_game.dart';

class GamePage extends StatefulWidget {
  /// 같은 숫자를 넣으면 같은 지도가 나와요. 비워 두면 매번 달라요.
  final int? seed;
  final AshVault? vault;

  /// 테스트나 화면 캡처에서 미리 준비한 판을 넣을 때만 써요.
  final FloorRun? initialRun;

  const GamePage({super.key, this.seed, this.vault, this.initialRun});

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
          onAshOffered: (n) => _vault.add(n),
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
              OutlinedButton(onPressed: () => AppRoutes.goHome(context), child: const Text('홈으로')),
              const SizedBox(height: 12),
              const Text(KeyboardControls.help,
                  key: Key('keyboard_help'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: WickColors.text, fontSize: 11)),
            ],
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
          _Panel(
            title: '1층 클리어!',
            message: '테스트 버전은 여기까지예요. 바친 재 ${_run.altar?.ashOffered ?? 0}개는 저장됐어요.'
                '${_run.traits.isEmpty ? '' : '\n고른 특성: ${_run.traits.map((t) => '${t.koreanName}(${t.description})').join(', ')} · 2층부터 적용돼요.'}',
            children: [
              FilledButton(key: const Key('clear_home_button'), onPressed: () => AppRoutes.goHome(context), child: const Text('홈으로')),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _restart, child: const Text('한 판 더')),
            ],
          ),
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

/// 올빼미 상점 창: 들고 있는 재로 기름이나 영혼 조각을 사요(가격은 기본값).
/// 올빼미는 수집가라서, 가진 유물을 유물마다 정한 값(데모는 재 5개)에 팔 수도 있어요.
class _ShopPanel extends StatelessWidget {
  final FloorRun run;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  const _ShopPanel({required this.run, required this.onChanged, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: '올빼미 상인',
      message: '"${run.owlLine ?? '재를 가져왔나? 빛을 나눠 주지.'}" (들고 있는 재 ${run.ashCarried}개)',
      children: [
        // 카운터 위 장식 피규어 2개: 팔지 않고, 누르면 올빼미가 한마디 해요.
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final f in OwlFigurine.values) ...[
            _figurineButton(f),
            if (f != OwlFigurine.values.last) const SizedBox(width: 18),
          ],
        ]),
        const SizedBox(height: 10),
        for (final item in ShopItem.values) ...[
          _shopButton(item),
          const SizedBox(height: 8),
        ],
        if (run.shopRelic != null) ...[
          _relicBuyButton(run.shopRelic!),
          const SizedBox(height: 8),
        ],
        if (run.relics.isNotEmpty) ...[
          const SizedBox(height: 4),
          const Text('수집가 올빼미가 유물을 사들여요. 팔면 그 효과는 사라져요.',
              textAlign: TextAlign.center, style: TextStyle(color: WickColors.mapTreasure, fontSize: 11)),
          const SizedBox(height: 6),
          for (final relic in run.relics.toList()) ...[
            _sellButton(relic),
            const SizedBox(height: 8),
          ],
        ],
        FilledButton(key: const Key('shop_close'), onPressed: onClose, child: const Text('닫기')),
      ],
    );
  }

  Widget _figurineButton(OwlFigurine figurine) {
    return GestureDetector(
      key: Key('figurine_${figurine.name}'),
      onTap: () {
        run.tapFigurine(figurine);
        onChanged();
      },
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 40,
          height: 46,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2420),
            border: Border.all(color: const Color(0xFF5A4A3A)),
          ),
          child: CustomPaint(painter: FigurinePainter(figurine)),
        ),
        const SizedBox(height: 3),
        Text(figurine.koreanName, style: const TextStyle(color: Color(0xFF9A93A8), fontSize: 10)),
      ]),
    );
  }

  /// 상점이 파는 유물 하나(12/19). 팔렸거나 재가 모자라면 흐리게 보여요.
  Widget _relicBuyButton(Relic relic) {
    final on = run.canBuyShopRelic;
    final label = run.shopRelicSold
        ? '${relic.koreanName} · 팔렸어요'
        : '유물: ${relic.koreanName} (${relic.description})  ·  재 ${Tuning.shopRelicPrice}';
    return GestureDetector(
      key: const Key('buy_relic'),
      onTap: on
          ? () {
              run.buyShopRelic();
              onChanged();
            }
          : null,
      child: Opacity(
        opacity: on ? 1 : 0.45,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF232A48),
            border: Border.all(color: WickColors.mapTreasure),
          ),
          child: Text(label,
              textAlign: TextAlign.center, style: const TextStyle(color: WickColors.text, fontSize: 13)),
        ),
      ),
    );
  }

  Widget _sellButton(Relic relic) {
    return GestureDetector(
      key: Key('sell_${relic.name}'),
      onTap: () {
        run.sellRelic(relic);
        onChanged();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2638),
          border: Border.all(color: WickColors.mapTreasure),
        ),
        child: Text(
          '${relic.koreanName} 팔기 (${relic.description})  ·  재 +${relic.sellPrice}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: WickColors.text, fontSize: 13),
        ),
      ),
    );
  }

  Widget _shopButton(ShopItem item) {
    final on = run.canBuy(item);
    final why = on
        ? null
        : run.ashCarried < item.price
            ? '재가 모자라요'
            : (item == ShopItem.oil ? '기름이 가득해요' : '영혼이 가득해요');
    return GestureDetector(
      key: Key('shop_${item.name}'),
      onTap: on
          ? () {
              run.buy(item);
              onChanged();
            }
          : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: on ? const Color(0xFF242B45) : const Color(0xFF1A1E2E),
          border: Border.all(color: on ? WickColors.mapShop : const Color(0xFF3A4566)),
        ),
        child: Text(
          '${item.koreanName}  ·  재 ${item.price}${why == null ? '' : '  ($why)'}',
          textAlign: TextAlign.center,
          style: TextStyle(color: on ? WickColors.text : const Color(0xFF6B6F80), fontSize: 13),
        ),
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
