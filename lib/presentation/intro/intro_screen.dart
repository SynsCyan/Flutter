// presentation 계층: 인트로(타이틀) 화면
//
// - 시간을 재서 IntroPainter에게 "지금 몇 초야"를 알려 줘요.
// - 인트로 중에 화면을 누르면 연출을 건너뛰어요.
// - 오른쪽 위 EN/KO 버튼을 누르면 제목이 WICK <-> 심지로 바뀌어요.
// - 인트로가 끝난 뒤 START를 누르면 "준비 중(COMING SOON)" 안내가 떠요.
//   (글자는 모두 도트로 직접 그려서, 글꼴 파일이 없어도 돼요.)
import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
  bool _showNotice = false;

  /// 폰(브라우저) 언어가 한국어면 "심지", 아니면 "WICK"으로 시작해요.
  late bool _english;
  Timer? _noticeTimer;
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
    _noticeTimer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  bool get _introDone => _t >= IntroTimeline.done;

  void _skipIntro() {
    _skip += IntroTimeline.done - _t;
    setState(() => _t = IntroTimeline.done);
  }

  void _pressStart() {
    _noticeTimer?.cancel();
    setState(() => _showNotice = true);
    _noticeTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showNotice = false);
    });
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
                    showNotice: _showNotice,
                    english: _english,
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
