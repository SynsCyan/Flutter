// presentation 계층: 메인 화면(로비)
//
// 인트로에서 START를 누르면 오는 화면이에요. 잼민이 로비 HTML을 Flutter로 옮겼어요.
// - 캐릭터·까마귀·철문을 한 번 누르면 살짝 튀어나오며 이름표가 떠요.
// - 고른 것을 한 번 더 누르면 동작해요.
//     까마귀 → 까마귀 상인(강화) 화면, 철문 → 문이 열리고 1층 게임(무기방)으로 들어가요.
//     골든 리트리버·다른 캐릭터 → 짧은 안내(데모는 골든 리트리버만)
// - 왼쪽 위 집 그림 → 인트로, 오른쪽 위 톱니바퀴 → 설정
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../infrastructure/lobby/lobby_art.dart';
import '../app_routes.dart';
import 'lobby_hotspots.dart';
import 'lobby_painter.dart';
import 'lobby_scene.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with SingleTickerProviderStateMixin {
  final LobbyScene _scene = LobbyScene();
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  ui.Image? _image = LobbyArt.background;
  String? _toast;
  double _toastLeft = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    if (_image == null) {
      LobbyArt.load().then((img) {
        if (mounted && img != null) setState(() => _image = img);
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    final entered = _scene.update(dt);
    if (_toast != null) {
      _toastLeft -= dt;
      if (_toastLeft <= 0) _toast = null;
    }
    setState(() {});
    if (entered) _enterCrypt();
  }

  Future<void> _enterCrypt() async {
    await Navigator.of(context).pushNamed(AppRoutes.game);
    // 게임에서 돌아오면(뒤로 가기) 문을 다시 닫아 둬요.
    if (!mounted) return;
    setState(() {
      _scene
        ..gate = GateState.closed
        ..gateOpen = 0
        ..dither = 0;
    });
  }

  void _showToast(String text) {
    _toast = text;
    _toastLeft = 2.6;
  }

  void _onTap(Offset local, Size size) {
    if (_scene.gate != GateState.closed) return; // 문이 열리는 중이면 기다려요.
    final art = LobbyLayout(size).toArt(local);
    if (lobbyHomeButton.inflate(6).contains(art)) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.intro);
      return;
    }
    if (lobbySettingButton.inflate(6).contains(art)) {
      Navigator.of(context).pushNamed(AppRoutes.setting);
      return;
    }
    final hit = _scene.hitTest(art);
    if (hit == null) {
      _scene.clear();
      return;
    }
    if (_scene.selectedId != hit.id) {
      _scene.select(hit.id);
      return;
    }
    // 고른 것을 한 번 더 눌렀어요.
    switch (hit.kind) {
      case LobbyAction.comingSoon:
      case LobbyAction.retriever:
        _scene.bump(hit.id);
        _showToast(hit.toast);
      case LobbyAction.ravenShop:
        _scene.clear();
        Navigator.of(context).pushNamed(AppRoutes.ravenMerchant);
      case LobbyAction.enterCrypt:
        _showToast(hit.toast);
        _scene.openGate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05050D),
      body: LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        final layout = LobbyLayout(size);
        final sel = _scene.selected;
        return GestureDetector(
          key: const Key('lobby_touch_area'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _onTap(d.localPosition, size),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: LobbyPainter(_scene, _image))),
            if (sel != null)
              _LobbyLabel(
                key: Key('lobby_label_${sel.id}'),
                hotspot: sel,
                at: layout.toScreen(Offset(sel.labelPos.dx * lobbyW, sel.labelPos.dy * lobbyH)),
                scale: layout.scale,
              ),
            if (_toast != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: size.height * 0.05,
                child: Center(child: _LobbyToast(key: const Key('lobby_toast'), text: _toast!, scale: layout.scale)),
              ),
          ]),
        );
      }),
    );
  }
}

/// 고른 것 위에 뜨는 도트풍 이름표(이름 + 할 일)
class _LobbyLabel extends StatelessWidget {
  const _LobbyLabel({super.key, required this.hotspot, required this.at, required this.scale});
  final LobbyHotspot hotspot;
  final Offset at;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final border = hotspot.cyan ? const Color(0xFF5EE6E0) : const Color(0xFFE8B04A);
    final fs = (22 * scale).clamp(9.0, 22.0);
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -1),
        child: IgnorePointer(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: fs * 0.8, vertical: fs * 0.45),
            decoration: BoxDecoration(
              color: const Color(0xF5191529),
              border: Border.all(color: border, width: (4 * scale).clamp(2.0, 4.0)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(hotspot.title,
                  style: TextStyle(fontFamily: 'Roboto', color: const Color(0xFFF2E6CC), fontSize: fs, height: 1.2)),
              SizedBox(height: fs * 0.25),
              Text(hotspot.action,
                  style: TextStyle(fontFamily: 'Roboto', color: border, fontSize: fs * 0.82, height: 1.2)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 화면 아래에 잠깐 떴다 사라지는 안내
class _LobbyToast extends StatelessWidget {
  const _LobbyToast({super.key, required this.text, required this.scale});
  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final fs = (22 * scale).clamp(9.0, 20.0);
    return IgnorePointer(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: fs, vertical: fs * 0.5),
        decoration: BoxDecoration(
          color: const Color(0xF5191529),
          border: Border.all(color: const Color(0xFF8C7BB0), width: 2),
        ),
        child: Text(text, style: TextStyle(fontFamily: 'Roboto', color: const Color(0xFFF2E6CC), fontSize: fs)),
      ),
    );
  }
}
