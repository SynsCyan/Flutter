// presentation 계층: 메인 화면(로비) 그리기
//
// 잼민이 로비 HTML의 render()를 그대로 옮겼어요. 그림 좌표는 1280x720이고, 화면에 맞춰 줄여 그려요.
// 1) 로비 그림  2) 가운데 철문(닫힘·열림)  3) 별·모닥불·불티·등불·까마귀 구슬
// 4) 고른 곳은 어둡게 깐 뒤 테두리 빛과 함께 살짝 키워 다시 그려요  5) 입장할 때 바둑판 무늬로 검게 덮어요
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../infrastructure/lobby/lobby_art.dart';
import 'lobby_hotspots.dart';
import 'lobby_scene.dart';

/// 화면 크기에 맞춰 로비 그림(1280x720)을 얼마나 줄이고 어디에 둘지(가운데, 비율 유지)
class LobbyLayout {
  LobbyLayout(Size size) {
    scale = math.min(size.width / lobbyW, size.height / lobbyH);
    offset = Offset((size.width - lobbyW * scale) / 2, (size.height - lobbyH * scale) / 2);
  }
  late final double scale;
  late final Offset offset;
  Offset toArt(Offset screen) => (screen - offset) / scale;
  Offset toScreen(Offset art) => offset + art * scale;
}

/// 그림에 그려진 홈·톱니바퀴 버튼 자리
const Rect lobbyHomeButton = Rect.fromLTWH(22, 22, 76, 74);
const Rect lobbySettingButton = Rect.fromLTWH(1182, 22, 76, 74);

class LobbyPainter extends CustomPainter {
  LobbyPainter(this.scene, this.art);
  final LobbyScene scene;
  final LobbyImages? art;

  static final Paint _pix = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  // 가운데 아치 문 자리(1280x720 기준)
  static const double _leftX = 534, _rightX = 746, _midX = 640, _springY = 248, _peakY = 148;
  static const double _bottomY = 386, _floorY = 394;

  static double _snap(double v) => (v / 4).roundToDouble() * 4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF05050D));
    final l = LobbyLayout(size);
    canvas.save();
    canvas.translate(l.offset.dx, l.offset.dy);
    canvas.scale(l.scale);
    canvas.clipRect(const Rect.fromLTWH(0, 0, lobbyW, lobbyH));
    final t = scene.t;
    _base(canvas);
    _idleBob(canvas, t);
    _gateOverlay(canvas, t);
    _ambient(canvas, t);
    var focus = 0.0;
    for (final s in scene.springs.values) {
      focus = math.max(focus, s.alpha);
    }
    if (focus > 0.01) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, lobbyW, lobbyH),
          Paint()..color = Color.fromRGBO(9, 7, 18, focus * 0.46));
    }
    for (final h in lobbyHotspots.reversed) {
      _popped(canvas, h, scene.springs[h.id]!, t);
    }
    if (scene.dither > 0) _dither(canvas, scene.dither);
    canvas.restore();
  }

  // 캐릭터 넷은 고르지 않았을 때 1픽셀씩 숨 쉬듯 위아래로 움직여요(잼민이 새 로비와 같게).
  static const _bobPhase = {'fox': 0.0, 'retriever': 1.4, 'cat': 2.7, 'bear': 4.1};

  void _idleBob(Canvas c, double t) {
    final a = art;
    if (a == null) return;
    for (final e in _bobPhase.entries) {
      if (e.key == scene.selectedId) continue;
      final bob = (math.sin(t * 2.2 + e.value) * 1.0).roundToDouble();
      final img = a.layers[e.key];
      if (bob == 0 || img == null) continue;
      final at = lobbyHotspots.firstWhere((h) => h.id == e.key).layer;
      c.drawImage(img, at + Offset(0, bob), _pix);
    }
  }

  void _base(Canvas canvas) {
    final img = art?.background;
    if (img == null) return;
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        const Rect.fromLTWH(0, 0, lobbyW, lobbyH), _pix);
  }

  void _fill(Canvas c, double x, double y, double w, double h, Color col) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = col);

  // ── 별·모닥불·불티·등불·구슬 ──
  static const _stars = [
    (346.0, 40.0, true, 0.2), (162.0, 68.0, false, 1.1), (244.0, 112.0, false, 2.4), (465.0, 78.0, false, 0.7),
    (545.0, 52.0, false, 3.1), (735.0, 64.0, false, 1.8), (798.0, 118.0, false, 2.9), (966.0, 58.0, false, 0.4),
    (1018.0, 98.0, false, 1.5), (1095.0, 72.0, false, 3.8),
  ];
  static const _lanterns = [(494.0, 282.0, 42.0), (785.0, 282.0, 42.0), (564.0, 534.0, 34.0), (828.0, 551.0, 34.0), (1001.0, 392.0, 38.0)];

  void _ambient(Canvas c, double t) {
    for (final (x, y, big, phase) in _stars) {
      final tw = 0.5 + 0.5 * math.sin(t * 2.1 + phase);
      if (tw < 0.35) continue;
      final a = tw > 0.8 ? 0.92 : (tw > 0.55 ? 0.58 : 0.28);
      final sx = _snap(x), sy = _snap(y);
      _fill(c, sx, sy, 4, 4, Color.fromRGBO(255, 246, 210, a));
      if (big && tw > 0.62) {
        final col = Color.fromRGBO(255, 246, 210, a * 0.6);
        _fill(c, sx - 4, sy, 4, 4, col);
        _fill(c, sx + 4, sy, 4, 4, col);
        _fill(c, sx, sy - 4, 4, 4, col);
        _fill(c, sx, sy + 4, 4, 4, col);
      }
    }
    final pulse = ((0.5 + 0.5 * math.sin(t * 4.2) + 0.25 * math.sin(t * 9.7)) * 2).roundToDouble() / 2;
    final ringA = 0.045 + pulse * 0.04;
    for (final (rx, ry, a) in [
      (196 + pulse * 14, 72 + pulse * 6, ringA * 0.55),
      (136 + pulse * 10, 50 + pulse * 4, ringA * 0.85),
      (86 + pulse * 6, 32 + pulse * 3, ringA * 1.15),
    ]) {
      c.drawOval(Rect.fromCenter(center: const Offset(640, 598), width: rx * 2, height: ry * 2),
          Paint()
            ..color = Color.fromRGBO(255, 185, 72, a)
            ..blendMode = BlendMode.plus);
    }
    final f1 = math.sin(t * 11.5), f2 = math.cos(t * 15.2), f3 = math.sin(t * 8.3);
    for (final (x, y, w, h, col) in [
      (624.0, 552 + f1 * 4, 12.0, 20.0, const Color.fromRGBO(255, 148, 41, 0.52)),
      (644.0, 544 + f2 * 6, 12.0, 24.0, const Color.fromRGBO(255, 148, 41, 0.48)),
      (634.0, 530 + f3 * 6, 10.0, 22.0, const Color.fromRGBO(255, 199, 90, 0.62)),
      (638 + f1 * 4, 506 + f2 * 8, 8.0, 12.0, const Color.fromRGBO(255, 168, 56, 0.68)),
      (628 + f3 * 4, 518 + f1 * 6, 6.0, 8.0, const Color.fromRGBO(255, 224, 125, 0.65)),
      (628.0, 560.0, 24.0, 20.0, Color.fromRGBO(255, 246, 210, 0.20 + pulse * 0.14)),
    ]) {
      _fill(c, _snap(x), _snap(y), w, h, col);
    }
    for (final e in scene.embers) {
      final p = e.life / e.maxLife;
      final ex = e.x + math.sin(t * e.swayFreq + e.phase) * e.swayAmp;
      final sz = p > 0.7 ? 2.0 : e.size;
      final a = p < 0.2 ? p / 0.2 : 1 - (p - 0.2) / 0.8;
      _fill(c, _snap(ex), _snap(e.y), sz, sz,
          p > 0.55 ? Color.fromRGBO(255, 130, 50, a * 0.9) : Color.fromRGBO(255, 235, 165, a * 0.95));
    }
    var i = 0;
    for (final (x, y, r) in _lanterns) {
      final lp = 0.5 + 0.5 * math.sin(t * 2.8 + i++ * 1.4);
      final a = 0.08 + lp * 0.07;
      c.drawRect(Rect.fromLTWH(_snap(x - r * 0.5), _snap(y - r * 0.5), _snap(r), _snap(r)),
          Paint()
            ..color = Color.fromRGBO(255, 199, 90, a * 0.7)
            ..blendMode = BlendMode.plus);
      c.drawRect(Rect.fromLTWH(_snap(x - 10), _snap(y - 10), 20, 20),
          Paint()
            ..color = Color.fromRGBO(255, 240, 175, a)
            ..blendMode = BlendMode.plus);
    }
    _orb(c, t, 1);
    for (final w in scene.wisps) {
      final wy = w.y - w.life * 44;
      final wx = w.x + math.sin(t * 2.4 + w.phase) * 7;
      _fill(c, _snap(wx), _snap(wy), w.size, w.size, Color.fromRGBO(92, 225, 230, (1 - w.life) * 0.8));
    }
  }

  void _orb(Canvas c, double t, double k) {
    final op = 0.5 + 0.5 * math.sin(t * 3.1);
    c.drawCircle(LobbyScene.orb, (32 + op * 12) * k,
        Paint()
          ..color = Color.fromRGBO(92, 225, 230, 0.14 + op * 0.14)
          ..blendMode = BlendMode.plus);
    c.drawCircle(LobbyScene.orb, (18 + op * 6) * k,
        Paint()
          ..color = Color.fromRGBO(226, 254, 255, 0.18 + op * 0.16)
          ..blendMode = BlendMode.plus);
  }

  // ── 가운데 철문 ──
  static double _archY(double x) {
    const rx = (_rightX - _leftX) / 2, ry = _springY - _peakY;
    final dx = (x - _midX) / rx;
    if (dx.abs() >= 1) return _springY;
    return _springY - ry * math.sqrt(math.max(0, 1 - dx * dx));
  }

  static Path _doorway() {
    const rx = (_rightX - _leftX) / 2, ry = _springY - _peakY;
    return Path()
      ..moveTo(_leftX, _floorY)
      ..lineTo(_leftX, _springY)
      ..arcTo(Rect.fromCenter(center: const Offset(_midX, _springY), width: rx * 2, height: ry * 2), math.pi, math.pi,
          false)
      ..lineTo(_rightX, _floorY)
      ..close();
  }

  void _gateOverlay(Canvas c, double t) {
    final open = scene.gateOpen;
    c.save();
    c.clipPath(_doorway());
    _fill(c, _leftX - 2, _peakY - 2, _rightX - _leftX + 4, _floorY - _peakY + 4, const Color(0xFF05050D));
    _fill(c, _leftX, _peakY, _rightX - _leftX, 22, const Color.fromRGBO(26, 28, 51, 0.45));
    if (open > 0.08) {
      final flick = 0.75 + 0.25 * math.sin(t * 9.5);
      final reveal = math.min(1.0, open * 1.15);
      _fill(c, _midX - 58 * reveal, _floorY - 12, 116 * reveal, 12, Color.fromRGBO(255, 180, 72, 0.14 * reveal * flick));
      _fill(c, _midX - 38 * reveal, _floorY - 4, 76 * reveal, 4, Color.fromRGBO(255, 235, 180, 0.22 * reveal * flick));
    }
    _leaf(c, -1, open, t);
    _leaf(c, 1, open, t);
    _fill(c, _leftX, _peakY, 4, _floorY - _peakY, const Color.fromRGBO(5, 5, 13, 0.35));
    _fill(c, _rightX - 4, _peakY, 4, _floorY - _peakY, const Color.fromRGBO(5, 5, 13, 0.35));
    c.restore();
  }

  void _leaf(Canvas c, int side, double open, double t) {
    final hingeX = side == -1 ? _leftX + 2 : _rightX - 2;
    const leafW = 104.0;
    final angle = open * 1.24, cosA = math.cos(angle), sinA = math.sin(angle);
    final dir = -side;
    final bars = <(double, double, double, double)>[]; // x, topY, botY, frac
    for (var i = 0; i < 6; i++) {
      final frac = i / 5;
      final closedX = hingeX + dir * (frac * (leafW - 4));
      final topArch = _archY(closedX) + 8;
      final x = hingeX + dir * (frac * (leafW - 4) * cosA);
      final lift = frac * sinA * 18;
      bars.add((x.roundToDouble(), (topArch + lift * 0.45).roundToDouble(), (_bottomY + lift).roundToDouble(), frac));
    }
    void rail(double Function(double f) yAt, double th) {
      for (var i = 0; i < bars.length - 1; i++) {
        final b1 = bars[i], b2 = bars[i + 1];
        final y1 = (yAt(b1.$4) + b1.$4 * sinA * 14).roundToDouble();
        final y2 = (yAt(b2.$4) + b2.$4 * sinA * 14).roundToDouble();
        final xMin = math.min(b1.$1, b2.$1);
        final w = math.max(2.0, (b2.$1 - b1.$1).abs() + 4);
        final yAvg = ((y1 + y2) / 2).roundToDouble();
        _fill(c, xMin, yAvg - 2, w, th + 4, const Color(0xFF05050D));
        _fill(c, xMin, yAvg, w, th, const Color(0xFF1A1C33));
        _fill(c, xMin, yAvg, w, 2, const Color(0xFF444A6C));
        _fill(c, xMin, yAvg + 2, w, math.max(1, th - 4), const Color(0xFF2C304D));
      }
    }

    rail((f) => _archY(hingeX + dir * (f * (leafW - 4))) + 42, 8);
    rail((_) => 298, 10);
    rail((_) => 368, 10);
    for (var i = 0; i < bars.length; i++) {
      final (x, top, bot, _) = bars[i];
      final edge = i == 0 || i == bars.length - 1;
      final bw = edge ? 8.0 : 6.0;
      final bx = x - (bw / 2).floorToDouble();
      final bh = bot - top;
      _fill(c, bx - 2, top, bw + 4, bh + 4, const Color(0xFF05050D));
      _fill(c, bx, top, bw, bh, const Color(0xFF1A1C33));
      _fill(c, bx + 1, top + 2, math.max(2, bw - 3), bh - 4, const Color(0xFF2C304D));
      _fill(c, side == -1 ? bx : bx + bw - 2, top + 2, 2, bh - 4, const Color(0xFF444A6C));
      if (i == 0) _fill(c, side == -1 ? bx : bx + bw - 2, 260, 2, 46, const Color.fromRGBO(255, 199, 90, 0.24));
      final fy = top - 10;
      _fill(c, x - 4, fy - 2, 8, 14, const Color(0xFF05050D));
      _fill(c, x - 2, fy + 2, 4, 10, const Color(0xFF2C304D));
      _fill(c, x - 1, fy - 1, 2, 5, const Color(0xFF444A6C));
      _fill(c, x - 5, fy + 8, 10, 3, const Color(0xFF1A1C33));
    }
    final edgeX = bars.last.$1;
    final lockW = math.max(4.0, (14 * cosA).roundToDouble());
    final lockX = side == -1 ? edgeX - lockW + 4 : edgeX - 4;
    final lockY = (288 + sinA * 14).roundToDouble();
    _fill(c, lockX - 2, lockY - 2, lockW + 4, 28, const Color(0xFF05050D));
    _fill(c, lockX, lockY, lockW, 24, const Color(0xFF1A1C33));
    _fill(c, lockX, lockY, lockW, 3, const Color(0xFF444A6C));
    _fill(c, lockX + 1, lockY + 3, math.max(1, lockW - 2), 18, const Color(0xFF2C304D));
    if (open < 0.35 && lockW >= 6) {
      final kx = side == -1 ? lockX + lockW - 5 : lockX + 2;
      _fill(c, kx, lockY + 8, 3, 9, const Color(0xFF05050D));
      final glint = 0.55 + 0.45 * math.sin(t * 3.2);
      _fill(c, kx + (side == -1 ? -2 : 3), lockY + 5, 2, 2,
          Color.fromRGBO(255, 235, 192, scene.selectedId == 'gate' ? 0.9 : 0.35 * glint));
    }
  }

  // ── 고른 곳 다시 그리기 ──
  // 12/20 잼민이 새 로비: 떼어 낸 그림을 다시 그리고, 그 모양 그대로 넓힌 둘레 빛을 깔아요
  // (시안님 요청 "외형선을 캐릭터 외형선보다 살짝 크게"). 그림이 없으면 누르는 다각형으로 대신해요.
  void _popped(Canvas c, LobbyHotspot h, HotspotSpring st, double t) {
    if (st.alpha <= 0.02) return;
    final a = h.pxAnchor;
    c.save();
    c.translate(a.dx, a.dy + st.y);
    c.scale(st.scale);
    c.translate(-a.dx, -a.dy);
    final layer = art?.layers[h.id];
    final rim = art?.rims[h.id];
    final glow = art?.glows[h.id];
    if (layer != null && rim != null && glow != null) {
      const pad = Offset(LobbyImages.rimPad, LobbyImages.rimPad);
      final glowAlpha = st.alpha * (0.65 + 0.35 * math.sin(t * 5));
      c.drawImage(glow, h.layer - pad, Paint()
        ..filterQuality = FilterQuality.none
        ..color = Color.fromRGBO(255, 255, 255, glowAlpha.clamp(0.0, 1.0)));
      final fade = Paint()
        ..filterQuality = FilterQuality.none
        ..color = Color.fromRGBO(255, 255, 255, st.alpha.clamp(0.0, 1.0));
      c.drawImage(rim, h.layer - pad, fade);
      c.drawImage(layer, h.layer, fade);
    } else {
      c.save();
      c.clipPath(Path()..addPolygon(h.pxPoly, true));
      _base(c);
      c.restore();
    }
    if (h.id == 'gate') {
      _gateOverlay(c, t);
      final gp = 0.5 + 0.5 * math.sin(t * 3.0);
      final p = Paint()
        ..color = Color.fromRGBO(255, 199, 90, 0.14 + gp * 0.1)
        ..blendMode = BlendMode.plus;
      c.drawRect(const Rect.fromLTWH(474, 262, 40, 40), p);
      c.drawRect(const Rect.fromLTWH(765, 262, 40, 40), p);
    }
    if (h.id == 'raven') _orb(c, t, 1.05);
    c.restore();
  }

  // ── 입장할 때 바둑판 무늬로 검게 덮기 ──
  static const _bayer = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];

  void _dither(Canvas c, double p) {
    final paint = Paint()..color = const Color(0xFF05050D);
    for (var r = 0; r < (lobbyH / 16).ceil(); r++) {
      for (var col = 0; col < (lobbyW / 16).ceil(); col++) {
        if (p >= (_bayer[r & 3][col & 3] + 0.5) / 16) {
          c.drawRect(Rect.fromLTWH(col * 16.0, r * 16.0, 16, 16), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(LobbyPainter old) => true;
}
