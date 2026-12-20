// presentation 계층: 인트로(타이틀) 화면
//
// 12/20: 잼민이 인트로 HTML을 그대로 뽑은 그림을 차례로 보여 줘요(IntroTimeline·IntroFrames).
// - 시간을 재서 지금 보여 줄 그림 번호를 골라요.
// - 인트로 중에 화면을 누르면 연출을 건너뛰어요.
// - 오른쪽 위 EN/KO 버튼을 누르면 제목이 WICK <-> 심지로 바뀌어요.
// - 인트로가 끝난 뒤 START(시작)를 누르면 메인 화면(로비)으로 가요.
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../infrastructure/intro/intro_frames.dart';
import '../app_routes.dart';
import 'intro_painter.dart';
import 'intro_timeline.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;
  double _skip = 0; // 건너뛰기를 누르면 이만큼 시간을 앞당겨요

  /// 폰(브라우저) 언어가 한국어면 "심지", 아니면 "WICK"으로 시작해요.
  late bool _english;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    final lang = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    _english = lang != 'ko';
    _ticker = createTicker((elapsed) {
      setState(() => _t = elapsed.inMicroseconds / 1e6 + _skip);
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _introDone => _t >= IntroTimeline.done;

  /// 지금 언어의 그림 모음 (처음 부를 때 읽기 시작해요)
  IntroFrames get _frames => IntroFrames.of(_english ? 'en' : 'ko', IntroTimeline.totalFrames);

  void _skipIntro() {
    _skip += IntroTimeline.done - _t;
    setState(() => _t = IntroTimeline.done);
  }

  void _pressStart() {
    // 인트로는 한 번만 보면 되니까, 메인(로비)으로 바꿔 끼워요(뒤로 가도 인트로로 안 돌아가요).
    Navigator.of(context).pushReplacementNamed(AppRoutes.main);
  }

  void _onTap(Offset position, Size size) {
    if (!_introDone) {
      _skipIntro();
      return;
    }
    final art = IntroLayout(size).toArt(position);
    if (TitlePlacement.languageButton.inflate(3).contains(art)) {
      setState(() => _english = !_english);
    } else if (TitlePlacement.startButton.contains(art)) {
      _pressStart();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _introDone ? _pressStart() : _skipIntro();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyL) {
      setState(() => _english = !_english); // L 키로 언어 바꾸기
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _onTap(d.localPosition, size),
              child: SizedBox.expand(
                child: CustomPaint(
                  painter: IntroPainter(
                    t: _t,
                    english: _english,
                    frame: _frames[IntroTimeline.frameAt(_t)],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
