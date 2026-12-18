// presentation 계층: 터치 조작 (가로 화면, 두 엄지)
//
// 자리는 hud_panels.dart의 HudLayout이 정해요(12/18 시안님 스케치).
// - 왼쪽 판 아래: 조이스틱 받침. 왼쪽 판을 누르면 받침이 가운데, 게임 화면 왼쪽을 누르면 누른 곳이 가운데
// - 오른쪽 판 아래: 맨 밑 큰 공격 버튼, 그 위 불꽃 버튼, 그 위 [구르기·특수키][랜턴 채우기(1초 길게)]
// - 오른쪽 판 맨 위: 일시정지
// 컴퓨터에서 시험할 때는 키보드도 돼요: keyboard_controls.dart (화살표 이동, D 공격, S 랜턴 공격, A 특수키)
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
              child: CustomPaint(
                painter: _StickPainter(_stickOrigin, _stickNow, l.stickRadius, l.stickCenter),
              ),
            ),
          ),
          // 오른쪽 판 아래: [구르기·특수키][랜턴 채우기] / [불꽃] / [공격]
          at(
            l.attackCenter,
            l.big,
            _HoldButton(
              key: const Key('attack_button'),
              size: l.big,
              label: '공격',
              icon: Icons.flash_on,
              onChanged: (down) => input.attackHeld = down,
            ),
          ),
          at(
            l.flameCenter,
            l.small,
            ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) => _TapButton(
                key: const Key('flame_button'),
                size: l.small,
                label: '불꽃',
                icon: Icons.local_fire_department,
                enabled: widget.run.flameAvailable,
                onTap: input.pressFlame,
              ),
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
                  onTap: input.pressSpecial,
                );
              },
            ),
          ),
          at(
            l.soulCenter,
            l.small,
            ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) => _HoldButton(
                key: const Key('soul_button'),
                size: l.small,
                label: '채우기',
                icon: Icons.favorite,
                progress: widget.run.soulHoldProgress,
                color: WickColors.soul,
                enabled: widget.run.souls.canFeedLantern(),
                onChanged: (down) => input.soulHeld = down,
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

class _StickPainter extends CustomPainter {
  final Offset? origin;
  final Offset? now;
  final double radius;
  final Offset home; // 왼쪽 판 아래 받침 자리
  _StickPainter(this.origin, this.now, this.radius, this.home);

  @override
  void paint(Canvas canvas, Size size) {
    final o = origin, n = now;
    if (o == null || n == null) {
      // 손을 안 댔을 때도 왼쪽 판 아래에 받침이 보여요.
      canvas.drawCircle(home, radius, Paint()..color = const Color(0x22FFFFFF));
      canvas.drawCircle(home, radius, Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      canvas.drawCircle(home, radius * 0.45, Paint()..color = const Color(0x55FFFFFF));
      return;
    }
    canvas.drawCircle(o, radius, Paint()..color = const Color(0x33FFFFFF));
    var d = n - o;
    if (d.distance > radius) d = d / d.distance * radius;
    canvas.drawCircle(o + d, radius * 0.45, Paint()..color = const Color(0x88FFFFFF));
  }

  @override
  bool shouldRepaint(_StickPainter old) => old.origin != origin || old.now != now || old.home != home;
}

class _TapButton extends StatelessWidget {
  final double size;
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _TapButton({
    super.key,
    required this.size,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: enabled ? (_) => onTap() : null,
      child: _ButtonFace(size: size, label: label, icon: icon, enabled: enabled),
    );
  }
}

class _HoldButton extends StatelessWidget {
  final double size;
  final String label;
  final IconData icon;
  final ValueChanged<bool> onChanged;
  final double progress;
  final Color? color;
  final bool enabled;

  const _HoldButton({
    super.key,
    required this.size,
    required this.label,
    required this.icon,
    required this.onChanged,
    this.progress = 0,
    this.color,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => onChanged(true),
      onPointerUp: (_) => onChanged(false),
      onPointerCancel: (_) => onChanged(false),
      child: Stack(alignment: Alignment.center, children: [
        _ButtonFace(size: size, label: label, icon: icon, enabled: enabled, color: color),
        if (progress > 0)
          SizedBox(
            width: size,
            height: size,
            child: CustomPaint(painter: _RingPainter(progress)),
          ),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(Offset.zero & size, -1.5708, 6.2832 * progress, false, Paint()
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

  const _ButtonFace({
    required this.size,
    required this.label,
    required this.icon,
    required this.enabled,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? (color ?? WickColors.text) : const Color(0xFF6B6B6B);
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
        if (label.isNotEmpty)
          Text(label, style: TextStyle(color: fg, fontSize: size * 0.16, height: 1)),
      ]),
    );
  }
}
