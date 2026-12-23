// presentation 계층: 메인 화면(로비)
//
// 인트로에서 시작을 누르면 오는 화면이에요. 12/20 밤 잼민이 최종 로비 HTML을 Flutter로 옮겼어요.
// - 캐릭터를 누르면 왼쪽 위에 정보 카드(이름·역할·설명)가 떠요. 다시 누르거나 카드 버튼을 누르면 출전 확정.
//   데모는 루멘(골든 리트리버)만 쓸 수 있어서, 다른 캐릭터는 "다음 업데이트에서 만나요" 안내가 떠요.
// - 까마귀 상인(오닉스)을 누르면 카드에 "상점 열기" 버튼 → 까마귀 상인 화면
// - 철문: 한 번 누르면 살짝 열리고, 한 번 더(또는 카드 버튼) 누르면 활짝 열리며 1층으로 들어가요.
// - 모닥불을 누르면 불티가 날려요.
// - 왼쪽 위 집 → 인트로, 오른쪽 위: 영혼 구슬 수 · 소리 켜기/끄기 · 설정
// - 소리(12/22): 로비 곡(Campfire Mystery 2곡 중 무작위)이 깔리고, 누를 때 딸깍, 철문이 열릴 때 철문 소리. 소리 버튼은 게임 전체 소리를 꺼요.
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/audio/sound_player.dart';
import '../../application/setting/setting_service.dart';
import '../../domain/audio/sound.dart';
import '../../domain/game/character.dart';
import '../../infrastructure/lobby/lobby_art.dart';
import '../app_routes.dart';
import '../setting/settings_panel.dart';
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
  LobbyImages? _art = LobbyArt.current;
  String? _toast;
  double _toastLeft = 0;

  /// 오른쪽 위 톱니바퀴로 여는 환경 설정 창(12/23 잼민이 디자인)
  bool _settingsOpen = false;

  /// 소리 켜기/끄기: 게임 전체 소리를 함께 꺼요.
  bool get _muted => Sounds.current.muted;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    Sounds.current.loop(Bgm.lobby);
    if (_art == null) {
      LobbyArt.load().then((art) {
        if (mounted && art != null) setState(() => _art = art);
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
    final hero = lobbySprite(_scene.confirmedId ?? 'retriever').character ?? Character.retriever;
    await Navigator.of(context).pushNamed(AppRoutes.game, arguments: hero);
    if (!mounted) return;
    Sounds.current.loop(Bgm.lobby); // 게임에서 돌아오면 다시 로비 곡
    setState(_scene.reset); // 게임에서 돌아오면 문을 다시 닫아 둬요.
  }

  /// 받침이 있으면 '이', 없으면 '가'(루멘이·엠버가)
  static String _subject(String word) {
    final c = word.codeUnitAt(word.length - 1);
    if (c < 0xAC00 || c > 0xD7A3) return '이';
    return (c - 0xAC00) % 28 == 0 ? '가' : '이';
  }

  void _showToast(String text) {
    _toast = text;
    _toastLeft = 2.4;
  }

  void _openShop() {
    _scene.clear();
    Navigator.of(context).pushNamed(AppRoutes.ravenMerchant);
  }

  void _confirmHero(String id) {
    final sp = lobbySprite(id);
    if (!sp.playable) {
      _showToast('${sp.label}(${sp.role})은 다음 업데이트에서 만나요.');
      return;
    }
    _scene.confirm(id);
    _showToast('${sp.label}${_subject(sp.label)} 등불을 들었어요. 가운데 철문을 눌러 지하묘지로 가요.');
  }

  /// 카드 아래 큰 버튼
  void _action() {
    final id = _scene.selectedId;
    if (id == null) return;
    if (id == 'gate') {
      Sounds.current.play(Sfx.gate);
      _scene.start();
    } else if (id == 'raven') {
      _openShop();
    } else {
      _confirmHero(id);
    }
  }

  void _onTap(Offset local, Size size) {
    if (_scene.busy) return; // 문이 열리는 중이면 기다려요.
    Sounds.current.loop(Bgm.lobby); // 웹은 화면을 한 번 눌러야 소리가 나요.
    final p = LobbyLayout(size).toArt(local);
    if (lobbyHomeButton.inflate(6).contains(p)) {
      Sounds.current.play(Sfx.uiClick);
      Navigator.of(context).pushReplacementNamed(AppRoutes.intro);
      return;
    }
    if (lobbySettingButton.inflate(4).contains(p)) {
      Sounds.current.play(Sfx.uiClick);
      _settingsOpen = !_settingsOpen;
      return;
    }
    if (lobbySoundButton.inflate(3).contains(p)) {
      SettingService.current.toggleSound(); // 설정 창의 [소리]와 같은 값이에요.
      if (!_muted) Sounds.current.play(Sfx.uiClick);
      return;
    }
    if (_settingsOpen) {
      _settingsOpen = false; // 설정 창 바깥을 누르면 닫혀요.
      return;
    }
    final art = _art;
    final hit = _scene.hitTest(p, alphaAt: art?.solidAt);
    switch (hit) {
      case null:
        _scene.clear();
      case 'fire':
        Sounds.current.play(Sfx.ignite);
        _scene.flare();
      case 'gate':
        Sounds.current.play(Sfx.gate);
        _scene.tapGate();
      case 'raven':
        Sounds.current.play(Sfx.uiClick);
        if (_scene.selectedId == 'raven') {
          _scene.clear();
        } else {
          _scene.select('raven');
        }
      default:
        Sounds.current.play(Sfx.uiClick);
        if (_scene.selectedId == hit) {
          _confirmHero(hit);
        } else {
          _scene.select(hit);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05040A),
      body: LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        final l = LobbyLayout(size);
        // 휴대폰에서는 그림이 작아져서 글자·버튼을 조금 크게 써요.
        final ui = (l.scale * 1.35).clamp(0.6, 1.2).toDouble();
        Rect onScreen(Rect r) => Rect.fromPoints(l.toScreen(r.topLeft), l.toScreen(r.bottomRight));
        final sel = _scene.selectedId;
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              key: const Key('lobby_touch_area'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _onTap(d.localPosition, size),
              child: CustomPaint(painter: LobbyPainter(_scene, _art, ambience: SettingService.current.value.ambience)),
            ),
          ),
          if (!_scene.busy) ...[
            _img('ui_home', onScreen(lobbyHomeButton)),
            if (_scene.confirmedId != null)
              _ConfirmedPill(
                text: '선택된 영웅: ${lobbySprite(_scene.confirmedId!).label} (${lobbySprite(_scene.confirmedId!).role})',
                at: l.toScreen(lobbyHomeButton.topRight + const Offset(8, 4)),
                ui: ui,
              ),
            _SoulBadge(rect: onScreen(lobbySoulBadge), count: 0, scale: l.scale),
            _img(_muted ? 'ui_muted' : 'ui_sound', onScreen(lobbySoundButton)),
            _img('ui_settings', onScreen(lobbySettingButton)),
          ],
          if (sel != null && !_scene.busy)
            Positioned(
              left: l.offset.dx + 14 * l.scale,
              top: l.offset.dy + 64 * l.scale,
              child: _InfoCard(
                key: const Key('lobby_card'),
                id: sel,
                gateHalf: _scene.gate == GateState.half,
                confirmed: _scene.confirmedId == sel,
                ui: ui,
                onClose: () => setState(_scene.clear),
                onAction: () => setState(_action),
              ),
            ),
          if (_settingsOpen && !_scene.busy)
            Positioned(
              right: l.offset.dx + 12 * l.scale,
              top: l.offset.dy + 64 * l.scale,
              child: SettingsPanel(ui: ui, onClose: () => setState(() => _settingsOpen = false)),
            ),
          if (_toast != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: l.offset.dy + 16 * l.scale,
              child: Center(child: _LobbyToast(key: const Key('lobby_toast'), text: _toast!, ui: ui)),
            ),
        ]);
      }),
    );
  }

  /// 누르는 건 아래 그림 판(GestureDetector)이 받아요. 버튼 그림은 보여 주기만 해요.
  Widget _img(String name, Rect r) => Positioned.fromRect(
        rect: r,
        child: IgnorePointer(
          child: Image.asset('assets/ui/lobby/$name.png',
              fit: BoxFit.fill, filterQuality: FilterQuality.none, gaplessPlayback: true),
        ),
      );
}

const _gold = Color(0xFFFFC75A), _goldSoft = Color(0xFFFFF6D2);
const _cyan = Color(0xFF5CE1E6), _cyanSoft = Color(0xFFE2FEFF);
const _text = Color(0xFFEDE8F7), _muted = Color(0xFFA49DBE), _outline = Color(0xFF0B0A18);

TextStyle _ts(double size, Color color, {bool bold = false, double? height}) => TextStyle(
      fontFamily: 'Roboto',
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      height: height,
      shadows: bold ? const [Shadow(color: _outline, offset: Offset(0, 2))] : null,
    );

/// 왼쪽 위 정보 카드(잼민이 돌 카드 틀). 캐릭터·까마귀·철문 설명과 큰 버튼.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    super.key,
    required this.id,
    required this.gateHalf,
    required this.confirmed,
    required this.ui,
    required this.onClose,
    required this.onAction,
  });

  final String id;
  final bool gateHalf, confirmed;
  final double ui;
  final VoidCallback onClose, onAction;

  @override
  Widget build(BuildContext context) {
    final gate = id == 'gate';
    final sp = gate ? null : lobbySprite(id);
    final cyan = sp?.cyan ?? false;
    final name = gate ? LobbyGate.label : sp!.label;
    final role = gate ? LobbyGate.role : sp!.role;
    final en = gate ? '${LobbyGate.en} · 현재: ${gateHalf ? '살짝 열림' : '닫힘'}' : sp!.en;
    final desc = gate ? LobbyGate.desc : sp!.desc;
    String? hint;
    String? action;
    if (gate) {
      if (gateHalf) action = '문 활짝 열고 게임 시작 ▶';
    } else if (sp!.isHero) {
      hint = confirmed ? '확정됨 · 출전 준비 완료' : (sp.playable ? '선택 중 · 다시 누르면 확정' : '다음 업데이트에서 만나요');
      if (!confirmed) action = '이 영웅으로 확정 ▶';
    } else {
      action = '상점 열기 ▶';
    }
    final accent = cyan ? _cyan : _gold;
    return Container(
      width: 372 * ui,
      constraints: BoxConstraints(minHeight: 212 * ui),
      padding: EdgeInsets.fromLTRB(28 * ui, 24 * ui, 28 * ui, 20 * ui),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/ui/lobby/${cyan ? 'ui_card_cyan' : 'ui_card_gold'}.png'),
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
        ),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(name, style: _ts(16 * ui, cyan ? _cyanSoft : _goldSoft, bold: true)),
          SizedBox(width: 8 * ui),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7 * ui, vertical: 2 * ui),
            decoration: BoxDecoration(
              color: cyan ? const Color(0xFF14363D) : const Color(0xFF3D2E18),
              border: Border.all(color: _outline, width: 2 * ui),
            ),
            child: Text(role, style: _ts(11 * ui, cyan ? _cyanSoft : _gold, bold: true)),
          ),
          const Spacer(),
          GestureDetector(
            key: const Key('lobby_card_close'),
            onTap: onClose,
            child: Image.asset('assets/ui/lobby/ui_close.png',
                width: 28 * ui, height: 28 * ui, filterQuality: FilterQuality.none),
          ),
        ]),
        SizedBox(height: 4 * ui),
        Text(en, style: _ts(11 * ui, _muted)),
        SizedBox(height: 6 * ui),
        Text(desc, style: _ts(13 * ui, _text, height: 1.52)),
        if (hint != null) ...[
          SizedBox(height: 7 * ui),
          Text(hint, style: _ts(12 * ui, accent, bold: true)),
        ],
        if (action != null)
          Center(
            child: Padding(
              padding: EdgeInsets.only(top: 8 * ui),
              child: GestureDetector(
                key: const Key('lobby_action'),
                onTap: onAction,
                child: Container(
                  width: 214 * ui,
                  height: 77 * ui,
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: 22 * ui),
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/ui/lobby/${cyan ? 'ui_btn_cyan' : 'ui_btn_gold'}.png'),
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                  child: FittedBox(child: Text(action, style: _ts(13 * ui, cyan ? _cyanSoft : _goldSoft, bold: true))),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// 오른쪽 위 영혼 구슬 수(까마귀 상인 강화에 써요. 모으는 방법은 다음 버전)
class _SoulBadge extends StatelessWidget {
  const _SoulBadge({required this.rect, required this.count, required this.scale});
  final Rect rect;
  final int count;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: IgnorePointer(
        child: Container(
          key: const Key('lobby_souls'),
          padding: EdgeInsets.fromLTRB(11 * scale, 0, 14 * scale, 0),
          decoration: const BoxDecoration(
            image: DecorationImage(
                image: AssetImage('assets/ui/lobby/ui_soul_badge.png'),
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none),
          ),
          child: Row(children: [
            Image.asset('assets/ui/lobby/ui_soul.png',
                width: 22 * scale, height: 22 * scale, filterQuality: FilterQuality.none),
            const Spacer(),
            Text('$count', style: _ts(15 * scale, _cyanSoft, bold: true)),
          ]),
        ),
      ),
    );
  }
}

/// 집 단추 옆 "선택된 영웅" 띠
class _ConfirmedPill extends StatelessWidget {
  const _ConfirmedPill({required this.text, required this.at, required this.ui});
  final String text;
  final Offset at;
  final double ui;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: IgnorePointer(
        child: Container(
          height: 34 * ui,
          padding: EdgeInsets.fromLTRB(8 * ui, 4 * ui, 12 * ui, 4 * ui),
          decoration: const BoxDecoration(
            image: DecorationImage(
                image: AssetImage('assets/ui/lobby/ui_pill.png'), fit: BoxFit.fill, filterQuality: FilterQuality.none),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/ui/lobby/ui_check.png',
                width: 18 * ui, height: 18 * ui, filterQuality: FilterQuality.none),
            SizedBox(width: 6 * ui),
            Text(text, style: _ts(11 * ui, _goldSoft, bold: true)),
          ]),
        ),
      ),
    );
  }
}

/// 화면 아래에 잠깐 떴다 사라지는 안내
class _LobbyToast extends StatelessWidget {
  const _LobbyToast({super.key, required this.text, required this.ui});
  final String text;
  final double ui;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * ui, vertical: 7 * ui),
        decoration: BoxDecoration(
          color: const Color(0xF518162A),
          border: Border.all(color: _gold, width: 2),
        ),
        child: Text(text, style: _ts(12 * ui, _goldSoft, bold: true)),
      ),
    );
  }
}
