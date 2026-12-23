// presentation 계층: 인트로(타이틀) 화면
//
// 12/20 밤 잼민이 최종 인트로(wick_intro_최종_사운드포함.html)로 바꿨어요. 배경은 골든 리트리버(루멘)예요.
// - 처음 7.6초: 깜깜한 화면에 큰 제목 → 심지에 불 → 막이 걷히며 배경 → 제목이 왼쪽 위로 → 부제 → 버튼
//   (그동안 화면을 누르면 바로 끝 장면으로 건너뛰어요)
// - 버튼이 나온 뒤: 오른쪽 위 EN/KO를 누르면 제목 글자(WICK ↔ 심지)가 바뀌고, 다른 곳을 누르면 시작해요.
//   Enter·Space = 건너뛰기/시작, L = 한/영
// - 시작하면 철문이 열리며 화면이 문으로 다가가고, 바둑판 무늬로 검게 덮인 뒤 메인 화면(로비)으로 가요.
// 소리(12/22): 오프닝 곡(The Lantern's Lullaby 2곡 중 무작위)이 깔리고, 1.65초 심지에 불붙을 때 랜턴 딸깍,
// EN/KO 누르면 딸깍, 시작하면 철문 소리가 나요.
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/audio/sound_player.dart';
import '../../domain/audio/sound.dart';
import '../../infrastructure/intro/intro_art.dart';
import '../app_routes.dart';
import 'intro_painter.dart';
import 'intro_timeline.dart';
import 'intro_title_layer.dart';

enum IntroPhase { intro, ready, opening }

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final FocusNode _focus = FocusNode();
  final IntroTitleLayer _title = IntroTitleLayer();
  ui.Image? _image = IntroArt.title;
  ui.Image? _layer;
  bool _decoding = false;
  Duration _last = Duration.zero;
  double _t = 0; // 화면이 열린 뒤 흐른 시간
  double _elapsed = 0; // 제목 연출 시간(건너뛰면 7.6초로)
  double _gate = 0; // 시작을 누른 뒤 흐른 시간
  IntroPhase _phase = IntroPhase.intro;
  bool _english = true; // HTML처럼 처음엔 WICK(영어)
  bool _left = false;
  bool _ignited = false; // 불붙는 소리를 냈는지
  bool _revealed = false; // 배경이 걷히는 소리를 냈는지

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    Sounds.current.loop(Bgm.title);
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

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.25);
    _last = now;
    setState(() {
      _t += dt;
      _elapsed += dt;
      if (_phase == IntroPhase.intro && _elapsed >= IntroTitleTimes.uiDone) _phase = IntroPhase.ready;
      if (_phase == IntroPhase.opening) _gate += dt;
    });
    if (!_ignited && _elapsed >= IntroTitleTimes.wickIgnite) {
      _ignited = true;
      Sounds.current.play(Sfx.ignite);
    }
    if (!_revealed && _elapsed >= IntroTitleTimes.revealStart) {
      _revealed = true; // 배경이 걷힐 때는 오프닝 곡이 이미 흘러서 따로 소리를 내지 않아요(12/22)
    }
    _redrawLayer();
    if (!_left && _phase == IntroPhase.opening && _gate >= IntroTimeline.end) {
      _left = true;
      // 인트로는 한 번만 보면 되니까, 메인(로비)으로 바꿔 끼워요(뒤로 가도 인트로로 안 돌아가요).
      Navigator.of(context).pushReplacementNamed(AppRoutes.main);
    }
  }

  /// 320x180 제목 판을 그려 그림으로 바꿔요(앞 그림을 다 바꾼 뒤에만 다음 것을 그려요).
  void _redrawLayer() {
    if (_decoding) return;
    _decoding = true;
    final bytes = _title.render(_elapsed, _elapsed, english: _english, showTitle: _phase != IntroPhase.opening);
    ui.decodeImageFromPixels(bytes, IntroTitleLayer.w, IntroTitleLayer.h, ui.PixelFormat.rgba8888, (img) {
      _decoding = false;
      if (!mounted) {
        img.dispose();
        return;
      }
      final old = _layer;
      _layer = img;
      old?.dispose();
    });
  }

  void _skip() {
    // 건너뛰면 지나간 연출 소리는 내지 않아요.
    _ignited = true;
    _revealed = true;
    _elapsed = IntroTitleTimes.uiDone;
    _phase = IntroPhase.ready;
  }

  void _start() {
    if (_phase != IntroPhase.ready) return;
    _phase = IntroPhase.opening;
    _gate = 0;
    Sounds.current.play(Sfx.gate);
  }

  void _onTap(Offset local, Size size) {
    Sounds.current.loop(Bgm.title); // 웹은 화면을 한 번 눌러야 소리가 나요. 누를 때 다시 틀어 봐요.
    if (_phase == IntroPhase.intro) {
      setState(_skip);
      return;
    }
    if (_phase != IntroPhase.ready) return;
    // 제목 판 좌표(320x180)로 바꿔서 EN/KO 버튼을 눌렀는지 봐요.
    final p = IntroLayout(size).toArt(local) / 4;
    const b = IntroTitleLayer.langButton;
    if (p.dx >= b.x && p.dx <= b.x + b.w && p.dy >= b.y && p.dy <= b.y + b.h) {
      Sounds.current.play(Sfx.uiClick);
      setState(() => _english = !_english);
    } else {
      setState(_start);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space) {
      setState(() => _phase == IntroPhase.intro ? _skip() : _start());
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyL) {
      Sounds.current.play(Sfx.uiClick);
      setState(() => _english = !_english);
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
        child: LayoutBuilder(builder: (context, box) {
          return GestureDetector(
            key: const Key('intro_touch_area'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _onTap(d.localPosition, box.biggest),
            child: SizedBox.expand(
              child: CustomPaint(
                painter: IntroPainter(
                  t: _t,
                  progress: _phase == IntroPhase.opening ? _gate : 0,
                  // 제목 판을 아직 못 그렸으면 막이 걷히기 전까지 배경을 숨겨요.
                  image: _layer == null && _elapsed < IntroTitleTimes.revealEnd ? null : _image,
                  layer: _layer,
                  lanternOn: _elapsed >= IntroTitleTimes.revealStart,
                  gateLeft: IntroArt.gateLeft,
                  gateRight: IntroArt.gateRight,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
