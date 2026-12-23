// presentation 계층: 1층 무기방(지도 밖) 무기 선택 화면 (12/23 시안님 스케치)
//
// 왼쪽: "무기 선택" 판에 무기 칸 3개(그림 · 이름 · 숫자 · 특징 · 장점/단점). 칸을 누르면 그 무기를 바로 들어요.
// 오른쪽: 게임 화면 그대로 무기방에 주인공이 고른 무기를 들고 서 있어요. 오른쪽 아래 [진행]을 누르면 1층으로 가요.
// 그림 틀은 올빼미 상점 화면(잼민이, 12/20) 조각을 같이 써요. 키보드: 위·아래로 고르고 Enter로 진행.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../domain/game/weapon.dart';
import '../../domain/game/weapon_info.dart';
import 'hero_layers.dart';
import 'hud_panels.dart';

const _gold = Color(0xFFFFC75A), _goldSoft = Color(0xFFFFF6D2);
const _text = Color(0xFFEDE8F7), _muted = Color(0xFFA9B0C6), _outline = Color(0xFF0B0A18);
const _good = Color(0xFF8FE3A0), _bad = Color(0xFFFF9A8A);

class WeaponSelectPanel extends StatefulWidget {
  const WeaponSelectPanel({super.key, required this.run, required this.onChanged, required this.onStart});
  final FloorRun run;
  final VoidCallback onChanged;
  final VoidCallback onStart;

  @override
  State<WeaponSelectPanel> createState() => _WeaponSelectPanelState();
}

class _WeaponSelectPanelState extends State<WeaponSelectPanel> {
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _pick(Weapon w) {
    if (widget.run.chooseWeapon(w)) widget.onChanged();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final list = widget.run.weaponChoices;
    final i = list.indexOf(widget.run.player.weapon);
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowUp) {
      _pick(list[(i - 1 + list.length) % list.length]);
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _pick(list[(i + 1) % list.length]);
    } else if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.keyD) {
      widget.onStart();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  static Widget _piece(String name, Rect slice) => Image.asset('assets/ui/shop/$name.png',
      fit: BoxFit.fill, centerSlice: slice, filterQuality: FilterQuality.none, gaplessPlayback: true);

  static TextStyle _ts(double size, Color color, {bool bold = false}) => TextStyle(
        fontFamily: 'Roboto',
        fontSize: size,
        color: color,
        height: 1.2,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        decoration: TextDecoration.none,
        shadows: bold ? const [Shadow(color: _outline, offset: Offset(0, 1.5))] : null,
      );

  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: LayoutBuilder(builder: (context, box) {
        final h = box.maxHeight, w = box.maxWidth;
        // 휴대폰 가로 화면(높이 약 400) 기준으로 글자 크기를 맞춰요.
        final u = (h / 400).clamp(0.75, 1.5).toDouble();
        final panelW = (w * 0.47).clamp(300.0, 520.0 * u).toDouble();
        return Stack(children: [
          Positioned(
            left: 10 * u,
            top: 10 * u,
            bottom: 10 * u,
            width: panelW,
            child: Stack(children: [
              Positioned.fill(child: _piece('panel_gold', const Rect.fromLTRB(62, 56, 207, 126))),
              Padding(
                padding: EdgeInsets.fromLTRB(26 * u, 22 * u, 26 * u, 22 * u),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('무기 선택', key: const Key('weapon_select_title'), style: _ts(17 * u, _goldSoft, bold: true)),
                  SizedBox(height: 2 * u),
                  Text('들고 갈 무기를 하나 골라요. 이번 판 동안은 바꿀 수 없어요.', style: _ts(10.5 * u, _muted)),
                  SizedBox(height: 8 * u),
                  for (final wpn in run.weaponChoices)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 6 * u),
                        child: _Row(
                          key: Key('weapon_choice_${wpn.name}'),
                          weapon: wpn,
                          selected: run.player.weapon == wpn,
                          u: u,
                          onTap: () => _pick(wpn),
                        ),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
          Positioned(
            right: 16 * u,
            bottom: 14 * u,
            width: 132 * u,
            height: 58 * u,
            child: GestureDetector(
              key: const Key('weapon_start_button'),
              onTap: widget.onStart,
              child: Stack(alignment: Alignment.center, children: [
                Positioned.fill(child: _piece('button_gold', const Rect.fromLTRB(28, 24, 111, 43))),
                Text('진행 ▶', style: _ts(17 * u, _goldSoft, bold: true)),
              ]),
            ),
          ),
        ]);
      }),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.weapon, required this.selected, required this.u, required this.onTap});
  final Weapon weapon;
  final bool selected;
  final double u;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final info = WeaponInfo.of(weapon);
    final icon = HeroLayers.iconFor(weapon);
    final ts = _WeaponSelectPanelState._ts;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(children: [
        Positioned.fill(
          child: _WeaponSelectPanelState._piece(
              selected ? 'row_selected_gold' : 'row_gold', const Rect.fromLTRB(30, 30, 160, 65)),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(14 * u, 8 * u, 14 * u, 8 * u),
          child: Row(children: [
            SizedBox(
              width: 40 * u,
              height: 40 * u,
              child: icon != null ? SpriteBox(icon, size: 40 * u) : const SizedBox(),
            ),
            SizedBox(width: 10 * u),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(weapon.koreanName, style: ts(13.5 * u, selected ? _gold : _goldSoft, bold: true)),
                    SizedBox(width: 8 * u),
                    Text('${weapon.isTwoHanded ? '양손' : '한손'} · ${WeaponInfo.stats(weapon)}',
                        style: ts(10 * u, _muted)),
                  ]),
                  SizedBox(height: 2 * u),
                  Text(info.feature, style: ts(11 * u, _text)),
                  Text('장점  ${info.pro}', style: ts(10.5 * u, _good)),
                  Text('단점  ${info.con}', style: ts(10.5 * u, _bad)),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
