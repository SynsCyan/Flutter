// presentation 계층: 인트로(타이틀) 화면
//
// 12/20: 잼민이 새 인트로(원본 기반)로 바꿨어요. 골든 리트리버 타이틀 그림 한 장이 나와요.
// - 화면 아무 곳이나 누르거나 Enter·Space를 누르면 시작해요.
// - 철문이 열리며 화면이 문으로 다가가고, 바둑판 무늬로 검게 덮인 뒤 메인 화면(로비)으로 가요.
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../infrastructure/intro/intro_art.dart';
import '../app_routes.dart';
import 'intro_painter.dart';
import 'intro_timeline.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final FocusNode _focus = FocusNode();
  ui.Image? _image = IntroArt.title;
  double _t = 0;
  double? _startedAt; // 시작을 누른 때(초). 아직 안 눌렀으면 null
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    if (_image == null) {
      IntroArt.load().then((img) {
        if (mounted && img != null) setState(() => _image = img);
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focus.dispose();
    super.dispose();
  }

  double get _progress => _startedAt == null ? 0 : _t - _startedAt!;

  void _tick(Duration elapsed) {
    setState(() => _t = elapsed.inMicroseconds / 1e6);
    if (!_left && _startedAt != null && _progress >= IntroTimeline.end) {
      _left = true;
      // 인트로는 한 번만 보면 되니까, 메인(로비)으로 바꿔 끼워요(뒤로 가도 인트로로 안 돌아가요).
      Navigator.of(context).pushReplacementNamed(AppRoutes.main);
    }
  }

  void _start() {
    if (_startedAt != null) return;
    setState(() => _startedAt = _t);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.space) {
      _start();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: GestureDetector(
          key: const Key('intro_touch_area'),
          behavior: HitTestBehavior.opaque,
          onTap: _start,
          child: SizedBox.expand(
            child: CustomPaint(painter: IntroPainter(t: _t, progress: _progress, image: _image)),
          ),
        ),
      ),
    );
  }
}
