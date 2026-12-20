// presentation 계층: 터치 조작 (가로 화면, 두 엄지)
//
// 자리는 hud_panels.dart의 HudLayout이 정해요(12/18 시안님 스케치).
// - 왼쪽 판 아래: 조이스틱 받침. 왼쪽 판을 누르면 받침이 가운데, 게임 화면 왼쪽을 누르면 누른 곳이 가운데
// - 오른쪽 판 아래: 맨 밑 큰 공격 버튼, 그 위 [구르기·특수키][랜턴]
//   랜턴: 짧게 누르면 불꽃 던지기, 1초 길게 누르면 영혼 1칸으로 기름 채우기(기획서 12/18)
// - 오른쪽 판 맨 위: 일시정지
// 컴퓨터에서 시험할 때는 키보드도 돼요: keyboard_controls.dart (화살표 이동, D 공격, S 랜턴 공격, A 특수키)
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../application/game/game_input.dart';
import '../../domain/game/geometry.dart';
import 'hud_panels.dart';
import 'keyboard_controls.dart';
import 'palette.dart';

class TouchControls extends StatefulWidget {
  final GameInput input;
  final FloorRun run;
  final ValueListenable<int> frame;
  final VoidCallback onPause;

  const TouchControls({
    super.key,
    required this.input,
    required this.run,
    required this.frame,
    required this.onPause,
  });

  @override
  State<TouchControls> createState() => _TouchControlsState();
}

class _TouchControlsState extends State<TouchControls> {
  double _stickRadius = 44;
  int? _stickPointer;
  Offset? _stickOrigin;
  Offset? _stickNow;
  final KeyboardControls _keyboard = KeyboardControls();
  final FocusNode _focus = FocusNode();

  GameInput get input => widget.input;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _updateStick() {
    final o = _stickOrigin, n = _stickNow;
    if (o == null || n == null) {
      input.move = _keyboardMove();
      return;
    }
    var d = (n - o) / _stickRadius;
    if (d.distance > 1) d = d / d.distance;
    input.move = Vec(d.dx, d.dy);
  }

  Vec _keyboardMove() => _keyboard.move;

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    final used = _keyboard.handle(e, input, onPause: widget.onPause);
    if (_stickOrigin == null) input.move = _keyboardMove();
    return used ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: LayoutBuilder(builder: (context, box) {
        final l = HudLayout(Size(box.maxWidth, box.maxHeight));
        Positioned at(Offset c, double size, Widget child) =>
            Positioned(left: c.dx - size / 2, top: c.dy - size / 2, child: child);
        return Stack(children: [
          // 왼쪽 판 + 화면 왼쪽 절반: 조이스틱
          // 왼쪽 판 안을 누르면 판 아래 받침이 가운데, 그 밖(게임 화면 왼쪽)은 누른 곳이 가운데예요.
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: box.maxWidth / 2,
            child: Listener(
              key: const Key('joystick_area'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                if (_stickPointer != null) return;
                final inPanel = e.localPosition.dx < l.panel;
                setState(() {
                  _stickRadius = l.stickRadius;
                  _stickPointer = e.pointer;
                  _stickOrigin = inPanel ? l.stickCenter : e.localPosition;
                  _stickNow = e.localPosition;
                });
                _updateStick();
              },
              onPointerMove: (e) {
                if (e.pointer != _stickPointer) return;
                setState(() => _stickNow = e.localPosition);
                _updateStick();
              },
              onPointerUp: (e) => _releaseStick(e.pointer),
              onPointerCancel: (e) => _releaseStick(e.pointer),
              child: _Stick(_stickOrigin, _stickNow, l.stickRadius, l.stickCenter),
            ),
          ),
          // 오른쪽 판 아래: [구르기·특수키][랜턴] / [공격]
          at(
            l.attackCenter,
            l.big,
            _HoldButton(
              key: const Key('attack_button'),
              size: l.big,
              label: '공격',
              icon: Icons.flash_on,
              art: 'button_attack',
              onChanged: (down) => input.attackHeld = down,
            ),
          ),
          at(
            l.specialCenter,
            l.small,
            ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) {
                final a = widget.run.specialAction;
                return _TapButton(
                  key: const Key('special_button'),
                  size: l.small,
                  label: specialLabel(a),
                  icon: switch (a) {
                    SpecialAction.talk => Icons.chat_bubble,
                    SpecialAction.select => Icons.touch_app,
                    SpecialAction.dodge => Icons.directions_run,
                  },
                  enabled: true,
                  art: a == SpecialAction.dodge ? 'button_dodge' : 'button_blank',
                  onTap: input.pressSpecial,
                );
              },
            ),
          ),
          at(
            l.lanternCenter,
            l.small,
            ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) => _LanternButton(
                key: const Key('lantern_button'),
                size: l.small,
                progress: widget.run.soulHoldProgress,
                flameReady: widget.run.flameAvailable,
                cooldown: widget.run.flameCooldownFraction,
                input: input,
              ),
            ),
          ),
          // 오른쪽 판 맨 위 오른쪽: 일시정지
          Positioned(
            right: l.gap,
            top: l.gap,
            child: _TapButton(
              key: const Key('pause_button'),
              size: l.pauseSize,
              label: '',
              icon: Icons.pause,
              enabled: true,
              art: 'button_pause',
              onTap: widget.onPause,
            ),
          ),
        ]);
      }),
    );
  }

  void _releaseStick(int pointer) {
    if (pointer != _stickPointer) return;
    setState(() {
      _stickPointer = null;
      _stickOrigin = null;
      _stickNow = null;
    });
    _updateStick();
  }
}

/// 특수키 글자: 잠긴 방(전투·함정)에서는 늘 '구르기', 나머지는 상황에 따라 바뀌어요.
String specialLabel(SpecialAction a) => switch (a) {
      SpecialAction.talk => '대화',
      SpecialAction.select => '선택',
      SpecialAction.dodge => '구르기',
    };

/// 조이스틱: 받침과 손잡이는 잼민이 HUD 프레임에서 자른 그림이에요(12/20).
/// 손을 안 댔을 때는 왼쪽 판 아래 자리에, 손을 대면 누른 자리에 받침이 생겨요.
class _Stick extends StatelessWidget {
  final Offset? origin;
  final Offset? now;
  final double radius;
  final Offset home;
  const _Stick(this.origin, this.now, this.radius, this.home);

  @override
  Widget build(BuildContext context) {
    final o = origin ?? home;
    var d = Offset.zero;
    if (origin != null && now != null) {
      d = now! - origin!;
      if (d.distance > radius) d = d / d.distance * radius;
    }
    final knob = radius * 0.95;
    Widget img(String name, Offset c, double r) => Positioned(
          left: c.dx - r,
          top: c.dy - r,
          width: r * 2,
          height: r * 2,
          child: Image.asset('assets/ui/hud/$name.png', filterQuality: FilterQuality.none, gaplessPlayback: true),
        );
    return Stack(clipBehavior: Clip.none, children: [
      img('stick_base', o, radius),
      img('stick_knob', o + d * 0.6, knob * 0.5),
    ]);
  }
}

/// 랜턴 버튼 하나에 두 가지: 짧게 톡(0.25초 안에 뗌) = 불꽃 던지기, 1초 꾹 = 기름 채우기.
/// 누르는 동안은 늘 '기름 채우기'로 세다가, 일찍 떼면 채우기는 취소되고 불꽃이 나가요.
class _LanternButton extends StatefulWidget {
  final double size;
  final double progress;
  final bool flameReady;
  final double cooldown; // 불꽃을 다시 던지기까지(1 → 0)
  final GameInput input;
  const _LanternButton({
    super.key,
    required this.size,
    required this.progress,
    required this.flameReady,
    this.cooldown = 0,
    required this.input,
  });

  static const Duration tapLimit = Duration(milliseconds: 250);

  @override
  State<_LanternButton> createState() => _LanternButtonState();
}

class _LanternButtonState extends State<_LanternButton> {
  Timer? _timer;
  bool _long = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _down() {
    _timer?.cancel();
    _long = false;
    _timer = Timer(_LanternButton.tapLimit, () => _long = true);
    widget.input.soulHeld = true;
  }

  void _up({required bool cancelled}) {
    _timer?.cancel();
    widget.input.soulHeld = false;
    if (!cancelled && !_long && widget.flameReady) widget.input.pressFlame();
    _long = false;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _down(),
      onPointerUp: (_) => _up(cancelled: false),
      onPointerCancel: (_) => _up(cancelled: true),
      child: Stack(alignment: Alignment.center, children: [
        // 불꽃을 막 던졌으면 다시 쓸 수 있을 때까지 흐리게 보여요.
        Opacity(
          opacity: widget.cooldown > 0 ? 0.45 : 1,
          child: _ButtonFace(
              size: widget.size,
              label: '랜턴',
              icon: Icons.local_fire_department,
              enabled: true,
              color: WickColors.oil,
              art: 'button_lantern',
              showLabel: false),
        ),
        if (widget.progress > 0)
          SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(painter: _RingPainter(widget.progress)),
          ),
      ]),
    );
  }
}

class _TapButton extends StatelessWidget {
  final double size;
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final String? art;

  const _TapButton({
    super.key,
    required this.size,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.art,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: enabled ? (_) => onTap() : null,
      child: _ButtonFace(size: size, label: label, icon: icon, enabled: enabled, art: art),
    );
  }
}

class _HoldButton extends StatelessWidget {
  final double size;
  final String label;
  final IconData icon;
  final ValueChanged<bool> onChanged;
  final String? art;

  const _HoldButton({
    super.key,
    required this.size,
    required this.label,
    required this.icon,
    required this.onChanged,
    this.art,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => onChanged(true),
      onPointerUp: (_) => onChanged(false),
      onPointerCancel: (_) => onChanged(false),
      child: _ButtonFace(size: size, label: label, icon: icon, enabled: true, art: art, showLabel: false),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
        Offset.zero & size,
        -1.5708,
        6.2832 * progress,
        false,
        Paint()
          ..color = WickColors.oil
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _ButtonFace extends StatelessWidget {
  final double size;
  final String label;
  final IconData icon;
  final bool enabled;
  final Color? color;

  /// 잼민이 HUD 프레임(12/20)에서 자른 버튼 그림 이름(assets/ui/hud/). 그림 안에 아이콘이 있어요.
  /// 'button_blank'처럼 빈 버튼이면 [icon]을 위에 얹어요.
  final String? art;
  final bool showLabel;

  const _ButtonFace({
    required this.size,
    required this.label,
    required this.icon,
    required this.enabled,
    this.color,
    this.art,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? (color ?? WickColors.text) : const Color(0xFF6B6B6B);
    final pic = art;
    if (pic != null) {
      return SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          Image.asset('assets/ui/hud/$pic.png',
              width: size, height: size, filterQuality: FilterQuality.none, gaplessPlayback: true),
          // 대화·고르기는 잼민이 아이콘(12/20)을 빈 버튼에 얹어요.
          if (pic == 'button_blank' && icon == Icons.chat_bubble)
            Image.asset('assets/sprites/icon_talk.png', width: size * 0.5, filterQuality: FilterQuality.none)
          else if (pic == 'button_blank' && icon == Icons.touch_app)
            Image.asset('assets/sprites/icon_pick.png', width: size * 0.46, filterQuality: FilterQuality.none)
          else if (pic == 'button_blank')
            Icon(icon, color: const Color(0xFFE8CFA0), size: size * 0.4),
          if (showLabel && label.isNotEmpty)
            Positioned(
              bottom: 0,
              child: Text(label,
                  style: TextStyle(
                      fontFamily: 'Roboto',
                      color: fg,
                      fontSize: size * 0.17,
                      height: 1,
                      shadows: const [Shadow(color: Color(0xFF000000), blurRadius: 2)])),
            ),
        ]),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: enabled ? const Color(0x44FFFFFF) : const Color(0x33555555),
        border: Border.all(color: fg.withValues(alpha: 0.7), width: 2),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: fg, size: size * 0.42),
        if (label.isNotEmpty) Text(label, style: TextStyle(color: fg, fontSize: size * 0.16, height: 1)),
      ]),
    );
  }
}
