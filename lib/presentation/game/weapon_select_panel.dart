// presentation 계층: 1층 무기방(지도 밖) 무기 선택 화면 (12/23 시안님 스케치)
//
// 왼쪽: "무기 선택" 판에 무기 칸 3개(그림 · 이름 · 숫자 · 특징 · 장점/단점). 칸을 누르면 그 무기를 바로 들어요.
// 오른쪽: 게임 화면 그대로 무기방에 주인공이 고른 무기를 들고 서 있어요. 오른쪽 아래 [진행]을 누르면 1층으로 가요.
// 그림 틀은 잼민이 무기 선택 조각(weapon_select_ui.png, 12/23)이에요. tool/art/weapon_select_ui.py로 잘라요.
// 키보드: 위·아래로 고르고 Enter로 진행.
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

  static Widget _piece(String name, [Rect? slice]) => Image.asset('assets/ui/weapon_select/$name.png',
      fit: BoxFit.fill, centerSlice: slice, filterQuality: FilterQuality.none, gaplessPlayback: true);

  // 조각 그림의 늘어나는 가운데 칸 (그림 픽셀 기준). 판 옆 쇠 고리와 칸 네 귀퉁이 X 표시는 안 늘어나요.
  static const Rect panelSlice = Rect.fromLTRB(40, 72, 161, 202);
  static const Rect rowSlice = Rect.fromLTRB(35, 30, 214, 49);
  static const Rect buttonSlice = Rect.fromLTRB(25, 20, 93, 42);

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
        const plaqueW = 133.0, plaqueH = 58.0, overhang = 20.0;
        return Stack(children: [
          Positioned(
            left: 10 * u,
            top: 6 * u,
            bottom: 10 * u,
            width: panelW,
            child: Stack(children: [
              Positioned.fill(top: overhang, child: _piece('panel', panelSlice)),
              Positioned(
                top: 0,
                left: (panelW - plaqueW) / 2,
                width: plaqueW,
                height: plaqueH,
                child: Stack(alignment: Alignment.center, children: [
                  Positioned.fill(child: _piece('plaque')),
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('무기 선택', key: const Key('weapon_select_title'), style: _ts(15, _goldSoft, bold: true)),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(36, plaqueH + 4, 36, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('들고 갈 무기를 하나 골라요. 이번 판 동안은 바꿀 수 없어요.',
                      textAlign: TextAlign.center, style: _ts(10.5 * u, _muted)),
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
            width: 140 * u,
            height: 62 * u,
            child: _StartButton(u: u, onTap: widget.onStart),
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
              selected ? 'row_selected' : 'row', _WeaponSelectPanelState.rowSlice),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16 * u, 12 * u, 32 * u, 11 * u),
          child: Row(children: [
            SizedBox(
              width: 48 * u,
              height: 48 * u,
              child: Stack(alignment: Alignment.center, children: [
                Positioned.fill(
                    child: _WeaponSelectPanelState._piece(selected ? 'icon_frame_selected' : 'icon_frame')),
                if (icon != null) SpriteBox(icon, size: 34 * u),
              ]),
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
                  SizedBox(height: 1 * u),
                  _Tagged(tag: 'tag_pro', label: '장점', text: info.pro, color: _good, u: u),
                  SizedBox(height: 1 * u),
                  _Tagged(tag: 'tag_con', label: '단점', text: info.con, color: _bad, u: u),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// 장점·단점 꼬리표(초록·빨강 판) 위에 낱말, 옆에 설명.
class _Tagged extends StatelessWidget {
  const _Tagged({required this.tag, required this.label, required this.text, required this.color, required this.u});
  final String tag, label, text;
  final Color color;
  final double u;

  @override
  Widget build(BuildContext context) {
    final ts = _WeaponSelectPanelState._ts;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 34 * u,
        height: 16 * u,
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(child: _WeaponSelectPanelState._piece(tag)),
          Text(label, style: ts(9 * u, _goldSoft, bold: true)),
        ]),
      ),
      SizedBox(width: 6 * u),
      Text(text, style: ts(10.5 * u, color)),
    ]);
  }
}

/// [진행] 버튼. 누르는 동안 눌린 그림으로 바뀌어요. 화살표 홈은 그림에 있어서 글자는 왼쪽에 둬요.
class _StartButton extends StatefulWidget {
  const _StartButton({required this.u, required this.onTap});
  final double u;
  final VoidCallback onTap;

  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    return GestureDetector(
      key: const Key('weapon_start_button'),
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: Stack(children: [
        Positioned.fill(
            child: _WeaponSelectPanelState._piece(
                _down ? 'button_down' : 'button', _WeaponSelectPanelState.buttonSlice)),
        Positioned.fill(
          right: 40 * u,
          child: Center(
            child: Text('진행', style: _WeaponSelectPanelState._ts(17 * u, _goldSoft, bold: true)),
          ),
        ),
      ]),
    );
  }
}
