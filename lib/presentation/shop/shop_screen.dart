// presentation 계층: 상인 상점 화면 (까마귀 상인·올빼미 상인이 같이 써요)
//
// 잼민이 상점 화면(12/20) 배치를 그대로 따라요. 1344×756 판에 그리고 화면 크기에 맞춰 늘려요.
//   왼쪽: 목록 판(탭, 물건 칸 5줄, 사기 버튼, 내 재화)
//   오른쪽 위: 상인 초상화 창 / 오른쪽 아래: 상점 방 바닥(캐릭터와 장식이 서는 자리)
// 모양은 같고 강조색만 달라요: 까마귀 = 청록, 올빼미 = 금색.
// 물건 칸을 누르면 고르고, [사기] 버튼을 누르면 사요. 키보드는 위·아래로 고르고 Enter로 사기, Esc로 닫기.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 강조색: 까마귀 상인은 청록, 올빼미 상인은 금색.
enum ShopAccent {
  teal(Color(0xFF5CE1E6)),
  gold(Color(0xFFFFC75A));

  final Color color;
  const ShopAccent(this.color);
}

/// 상인 초상화 4장: 보통, 눈 감음, 손짓, 웃음.
enum ShopMerchant {
  owl('owl'),
  raven('raven');

  final String file;
  const ShopMerchant(this.file);
}

/// 물건 칸 하나.
class ShopEntry {
  final Key key;
  final String icon; // assets/ui/shop/ 안의 그림 이름, 또는 'assets/...png' 전체 경로
  final String name;
  final String description;

  /// 값 글자(예: '3'). 비우면 가격표를 그리지 않아요.
  final String? price;

  /// 살 수 없으면 이유를 적어요(예: '재가 모자라요'). null이면 살 수 있어요.
  final String? blocked;
  final bool sold;
  final VoidCallback? onBuy;

  const ShopEntry({
    required this.key,
    required this.icon,
    required this.name,
    required this.description,
    this.price,
    this.blocked,
    this.sold = false,
    this.onBuy,
  });

  bool get canBuy => !sold && blocked == null && onBuy != null;
}

/// 탭 하나: 이름, 물건 목록, 사기 버튼 글자(사기·팔기·강화).
class ShopTab {
  final String label;
  final List<ShopEntry> entries;
  final String actionLabel;

  /// 목록이 비었을 때 보여 줄 말.
  final String emptyText;
  const ShopTab({required this.label, required this.entries, this.actionLabel = '사기', this.emptyText = ''});
}

class ShopScreen extends StatefulWidget {
  final ShopMerchant merchant;
  final ShopAccent accent;
  final String merchantName;

  /// 상인이 지금 하는 말.
  final String line;
  final List<ShopTab> tabs;
  final String currencyIcon;
  final String currencyText;
  final VoidCallback onClose;

  /// 산 뒤에 상인이 하는 말.
  final String thanksLine;

  /// 방 바닥(오른쪽 아래)에 더 얹을 것들: 1344×756 판 위치로 놓아요.
  final List<Widget> floor;

  const ShopScreen({
    super.key,
    required this.merchant,
    required this.accent,
    required this.merchantName,
    required this.line,
    required this.tabs,
    required this.currencyIcon,
    required this.currencyText,
    required this.onClose,
    this.thanksLine = '좋은 거래였어.',
    this.floor = const [],
  });

  static const double width = 1344, height = 756;
  static const int rowsShown = 5;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  static const _dir = 'assets/ui/shop/';
  static const _text = Color(0xFFF2E6CC);
  static const _dim = Color(0xFF8A86A0);

  int _tab = 0;
  int _selected = 0;
  int _scroll = 0;

  /// 지금 표정: 0 보통, 1 눈 감음, 2 손짓, 3 웃음.
  int _face = 0;
  String? _spoken;
  bool _pressed = false;
  Timer? _faceTimer;
  Timer? _blinkTimer;
  final _focus = FocusNode();

  String get _accent => widget.accent == ShopAccent.teal ? 'teal' : 'gold';
  ShopTab get _current => widget.tabs[_tab.clamp(0, widget.tabs.length - 1)];
  List<ShopEntry> get _entries => _current.entries;
  ShopEntry? get _chosen => _entries.isEmpty ? null : _entries[_selected.clamp(0, _entries.length - 1)];

  @override
  void initState() {
    super.initState();
    // 4초마다 한 번 눈을 깜빡여요.
    _blinkTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _face != 0) return;
      _showFace(1, const Duration(milliseconds: 180));
    });
  }

  @override
  void didUpdateWidget(covariant ShopScreen old) {
    super.didUpdateWidget(old);
    if (old.line != widget.line) _spoken = null; // 상인이 새로 한 말이 먼저예요.
  }

  @override
  void dispose() {
    _faceTimer?.cancel();
    _blinkTimer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _showFace(int face, Duration time) {
    _faceTimer?.cancel();
    setState(() => _face = face);
    _faceTimer = Timer(time, () {
      if (mounted) setState(() => _face = 0);
    });
  }

  void _select(int i) {
    if (i < 0 || i >= _entries.length) return;
    setState(() {
      _selected = i;
      if (_selected < _scroll) _scroll = _selected;
      if (_selected >= _scroll + ShopScreen.rowsShown) _scroll = _selected - ShopScreen.rowsShown + 1;
      _spoken = null;
    });
    _showFace(2, const Duration(milliseconds: 900));
  }

  void _buy() {
    final e = _chosen;
    if (e == null || !e.canBuy) {
      if (e != null) setState(() => _spoken = e.sold ? '그건 이미 팔렸어.' : e.blocked);
      return;
    }
    e.onBuy!();
    setState(() {
      _spoken = widget.thanksLine;
      final n = _entries.length;
      if (_selected >= n) _selected = n == 0 ? 0 : n - 1;
      _scroll = _scroll.clamp(0, (n - ShopScreen.rowsShown).clamp(0, n));
    });
    _showFace(3, const Duration(milliseconds: 1400));
  }

  void _setTab(int i) {
    if (i == _tab) return;
    setState(() {
      _tab = i;
      _selected = 0;
      _scroll = 0;
      _spoken = null;
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      widget.onClose();
    } else if (k == LogicalKeyboardKey.arrowUp) {
      _select(_selected - 1);
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _select(_selected + 1);
    } else if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight) {
      if (widget.tabs.length > 1) _setTab((_tab + (k == LogicalKeyboardKey.arrowLeft ? -1 : 1)) % widget.tabs.length);
    } else if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.keyD) {
      _buy();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---------- 그림 조각 ----------

  Widget _img(String name, {double? w, double? h, Rect? slice, BoxFit fit = BoxFit.fill}) => Image.asset(
        name.contains('/') ? name : '$_dir$name.png',
        width: w,
        height: h,
        fit: fit,
        centerSlice: slice,
        filterQuality: FilterQuality.none,
        gaplessPlayback: true,
      );

  Widget _at(double x, double y, double w, double h, Widget child) =>
      Positioned(left: x, top: y, width: w, height: h, child: child);

  TextStyle _style(double size, {Color color = _text}) =>
      TextStyle(fontFamily: 'Roboto', fontSize: size, color: color, height: 1.15, decoration: TextDecoration.none);

  Widget _label(String text, double size, {Color color = _text, TextAlign align = TextAlign.center, int lines = 1}) =>
      Text(text, textAlign: align, maxLines: lines, overflow: TextOverflow.ellipsis, style: _style(size, color: color));

  // 9칸 늘리기 기준(조각 그림 안의 가운데 네모)
  static const _panelSlice = Rect.fromLTRB(62, 56, 207, 126);
  static const _rowSlice = Rect.fromLTRB(30, 30, 160, 65);
  static const _buttonSlice = Rect.fromLTRB(28, 24, 111, 43);
  static const _windowSlice = Rect.fromLTRB(52, 42, 559, 108);
  static const _tagSlice = Rect.fromLTRB(26, 22, 114, 48);

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    final entries = _entries;
    final shown = entries.skip(_scroll).take(ShopScreen.rowsShown).toList();
    final chosen = _chosen;
    final words = _spoken ?? widget.line;
    final accent = widget.accent.color;

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: ColoredBox(
        color: const Color(0xFF07080F),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: ShopScreen.width,
              height: ShopScreen.height,
              child: Stack(clipBehavior: Clip.hardEdge, children: [
                const Positioned.fill(child: ColoredBox(color: Color(0xFF0D0F1D))),
                // 오른쪽 아래 상점 방
                _at(575, 448, 769, 308, _img('room_bg')),
                ...widget.floor,

                // 오른쪽 위 초상화 창: 어두운 벽돌 벽 + 상인 + 테두리
                _at(604, 26, 714, 405, const CustomPaint(painter: _BrickWall())),
                Positioned(
                  left: 604,
                  top: 26,
                  width: 714,
                  height: 405,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _img('${widget.merchant.file}_$_face', h: 392, fit: BoxFit.contain),
                  ),
                ),
                _at(590, 12, 742, 433, _img('window_$_accent', slice: _windowSlice)),

                // 상인 이름표와 말
                _at(610, 452, 702, 94, _img('row_$_accent', slice: _rowSlice)),
                _at(636, 462, 650, 30, _label(widget.merchantName, 22, color: accent, align: TextAlign.left)),
                _at(
                    636,
                    492,
                    650,
                    48,
                    _label(chosen == null || _spoken != null ? '"$words"' : '"$words"  ·  ${chosen.description}', 19,
                        align: TextAlign.left, lines: 2)),

                // 왼쪽 목록 판
                _at(12, 12, 564, 734, _img('panel_$_accent', slice: _panelSlice)),
                for (var i = 0; i < tabs.length; i++) _tabButton(i),
                _at(508, 26, 52, 52,
                    GestureDetector(key: const Key('shop_close'), onTap: widget.onClose, child: _img('close'))),
                for (var i = 0; i < shown.length; i++) _row(shown[i], _scroll + i, 140.0 + i * 99),
                if (entries.isEmpty)
                  _at(70, 300, 450, 120, Center(child: _label(_current.emptyText, 22, color: _dim, lines: 3))),
                if (_scroll > 0)
                  _at(536, 150, 30, 32,
                      GestureDetector(onTap: () => setState(() => _scroll--), child: _img('arrow_up'))),
                if (_scroll + ShopScreen.rowsShown < entries.length)
                  _at(536, 590, 30, 32,
                      GestureDetector(onTap: () => setState(() => _scroll++), child: _img('arrow_down'))),

                // 사기 버튼과 내 재화
                _at(
                  55,
                  652,
                  220,
                  64,
                  GestureDetector(
                    key: const Key('shop_buy'),
                    onTapDown: (_) => setState(() => _pressed = true),
                    onTapUp: (_) => setState(() => _pressed = false),
                    onTapCancel: () => setState(() => _pressed = false),
                    onTap: _buy,
                    child: Stack(fit: StackFit.expand, children: [
                      _img(_pressed ? 'button_down_$_accent' : 'button_$_accent', slice: _buttonSlice),
                      Center(
                        child: _label(_current.actionLabel, 26, color: chosen != null && chosen.canBuy ? _text : _dim),
                      ),
                    ]),
                  ),
                ),
                _at(330, 652, 205, 64, _img('price_tag', slice: _tagSlice)),
                _at(346, 662, 56, 44, _img(widget.currencyIcon, fit: BoxFit.contain)),
                _at(
                    406,
                    664,
                    118,
                    40,
                    Align(
                        alignment: Alignment.centerLeft,
                        child: _label(widget.currencyText, 26, align: TextAlign.left))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabButton(int i) {
    final on = i == _tab;
    const w = 220.0;
    return _at(
      58 + i * (w + 14),
      on ? 40 : 46,
      w,
      on ? 64 : 58,
      GestureDetector(
        key: Key('shop_tab_$i'),
        onTap: () => _setTab(i),
        child: Opacity(
          opacity: on ? 1 : 0.7,
          child: Stack(fit: StackFit.expand, children: [
            _img(on ? 'button_$_accent' : 'button_down_$_accent', slice: _buttonSlice),
            Center(child: _label(widget.tabs[i].label, 24, color: on ? _text : _dim)),
          ]),
        ),
      ),
    );
  }

  Widget _row(ShopEntry e, int index, double y) {
    final selected = index == _selected;
    final piece = e.sold ? 'row_sold_$_accent' : (selected ? 'row_selected_$_accent' : 'row_$_accent');
    final faded = e.sold || e.blocked != null;
    return _at(
      55,
      y,
      480,
      88,
      GestureDetector(
        key: e.key,
        behavior: HitTestBehavior.opaque,
        onTap: () {
          // 고른 칸을 한 번 더 누르면 바로 사요.
          if (selected) {
            _buy();
          } else {
            _select(index);
          }
        },
        child: Stack(fit: StackFit.expand, children: [
          _img(piece, slice: _rowSlice),
          Positioned(
            left: 18,
            top: 12,
            width: 64,
            height: 64,
            child: Opacity(opacity: faded ? 0.5 : 1, child: _img(e.icon, fit: BoxFit.contain)),
          ),
          Positioned(
            left: 96,
            top: 12,
            right: e.price == null ? 20 : 132,
            height: 64,
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(e.name, 22, color: faded ? _dim : _text, align: TextAlign.left),
                  if (e.sold || e.blocked != null)
                    _label(e.sold ? '팔렸어요' : e.blocked!, 16, color: const Color(0xFFE58A7A), align: TextAlign.left),
                ]),
          ),
          if (e.price != null) ...[
            Positioned(right: 14, top: 16, width: 112, height: 56, child: _img('price_tag', slice: _tagSlice)),
            Positioned(
                right: 82, top: 26, width: 38, height: 36, child: _img(widget.currencyIcon, fit: BoxFit.contain)),
            Positioned(
              right: 20,
              top: 16,
              width: 60,
              height: 56,
              child: Center(child: _label(e.price!, 24, color: faded ? _dim : _text)),
            ),
          ],
        ]),
      ),
    );
  }
}

/// 초상화 창 안쪽의 어두운 벽돌 벽.
class _BrickWall extends CustomPainter {
  const _BrickWall();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1B1830));
    final mortar = Paint()..color = const Color(0xFF13111F);
    final light = Paint()..color = const Color(0xFF221E3A);
    const bw = 64.0, bh = 32.0;
    for (var row = 0; row * bh < size.height; row++) {
      final y = row * bh;
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 4), mortar);
      final shift = row.isOdd ? bw / 2 : 0.0;
      for (var x = -shift; x < size.width; x += bw) {
        canvas.drawRect(Rect.fromLTWH(x, y, 4, bh), mortar);
        canvas.drawRect(Rect.fromLTWH(x + 4, y + 4, bw - 8, 4), light);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BrickWall oldDelegate) => false;
}
