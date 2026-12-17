// presentation 계층: 터치 조작 (가로 화면, 두 엄지)
//
// - 왼쪽 절반: 손가락을 댄 곳이 가운데인 가상 조이스틱(이동)
// - 오른쪽 아래: 큰 일반 공격 버튼, 그 위에 랜턴 불꽃 버튼, 왼쪽에 특수키 (L자)
// - 오른쪽 위: 일시정지 아래의 작은 영혼 넣기 버튼(1초 길게 누르기)
// 컴퓨터에서 시험할 때는 키보드도 돼요: WASD/화살표 이동, J 공격, K 불꽃, L 특수키, H 영혼 넣기.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../application/game/game_input.dart';
import '../../domain/game/geometry.dart';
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
  static const double _stickRadius = 44;
  int? _stickPointer;
  Offset? _stickOrigin;
  Offset? _stickNow;
  final Set<LogicalKeyboardKey> _keys = {};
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

  Vec _keyboardMove() {
    var x = 0.0, y = 0.0;
    bool k(LogicalKeyboardKey a, LogicalKeyboardKey b) =>
        _keys.contains(a) || _keys.contains(b);
    if (k(LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft)) x -= 1;
    if (k(LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight)) x += 1;
    if (k(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp)) y -= 1;
    if (k(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown)) y += 1;
    return Vec(x, y).normalized;
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    final key = e.logicalKey;
    if (e is KeyDownEvent) {
      _keys.add(key);
      if (key == LogicalKeyboardKey.keyK) input.pressFlame();
      if (key == LogicalKeyboardKey.keyL) input.pressSpecial();
      if (key == LogicalKeyboardKey.escape) widget.onPause();
    } else if (e is KeyUpEvent) {
      _keys.remove(key);
    }
    input.attackHeld = _keys.contains(LogicalKeyboardKey.keyJ) ||
        _keys.contains(LogicalKeyboardKey.space);
    input.soulHeld = _keys.contains(LogicalKeyboardKey.keyH);
    if (_stickOrigin == null) input.move = _keyboardMove();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: LayoutBuilder(builder: (context, box) {
        final h = box.maxHeight;
        final big = (h * 0.24).clamp(56.0, 96.0);
        final small = big * 0.7;
        final margin = (h * 0.06).clamp(12.0, 32.0);
        return Stack(children: [
          // 왼쪽 절반: 조이스틱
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
                setState(() {
                  _stickPointer = e.pointer;
                  _stickOrigin = e.localPosition;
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
                painter: _StickPainter(_stickOrigin, _stickNow, _stickRadius),
              ),
            ),
          ),
          // 오른쪽 아래 L자 버튼
          Positioned(
            right: margin,
            bottom: margin,
            child: _HoldButton(
              key: const Key('attack_button'),
              size: big,
              label: '공격',
              icon: Icons.flash_on,
              onChanged: (down) => input.attackHeld = down,
            ),
          ),
          Positioned(
            right: margin + (big - small) / 2,
            bottom: margin + big + 10,
            child: ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) => _TapButton(
                key: const Key('flame_button'),
                size: small,
                label: '불꽃',
                icon: Icons.local_fire_department,
                enabled: widget.run.flameAvailable,
                onTap: input.pressFlame,
              ),
            ),
          ),
          Positioned(
            right: margin + big + 10,
            bottom: margin + (big - small) / 2,
            child: ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) {
                final a = widget.run.specialAction;
                return _TapButton(
                  key: const Key('special_button'),
                  size: small,
                  label: switch (a) {
                    SpecialAction.talk => '대화',
                    SpecialAction.select => '선택',
                    SpecialAction.dodge => '회피',
                  },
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
          // 오른쪽 위: 일시정지, 그 아래 영혼 넣기
          Positioned(
            right: margin * 0.6,
            top: margin * 0.6,
            child: _TapButton(
              key: const Key('pause_button'),
              size: 40,
              label: '',
              icon: Icons.pause,
              enabled: true,
              onTap: widget.onPause,
            ),
          ),
          Positioned(
            right: margin * 0.6,
            top: margin * 0.6 + 48,
            child: ValueListenableBuilder<int>(
              valueListenable: widget.frame,
              builder: (_, __, ___) => _HoldButton(
                key: const Key('soul_button'),
                size: 40,
                label: '',
                icon: Icons.favorite,
                progress: widget.run.soulHoldProgress,
                color: WickColors.soul,
                enabled: widget.run.souls.canFeedLantern(),
                onChanged: (down) => input.soulHeld = down,
              ),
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

class _StickPainter extends CustomPainter {
  final Offset? origin;
  final Offset? now;
  final double radius;
  _StickPainter(this.origin, this.now, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final o = origin, n = now;
    if (o == null || n == null) return;
    canvas.drawCircle(o, radius, Paint()..color = const Color(0x33FFFFFF));
    var d = n - o;
    if (d.distance > radius) d = d / d.distance * radius;
    canvas.drawCircle(o + d, radius * 0.45, Paint()..color = const Color(0x88FFFFFF));
  }

  @override
  bool shouldRepaint(_StickPainter old) => old.origin != origin || old.now != now;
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
