// presentation 계층: 메인 화면(로비) 그리기
//
// 12/20 밤 잼민이 최종 로비 HTML의 render()를 옮겼어요. 그림 좌표는 1280x720이고, 화면에 맞춰 줄여 그려요.
// 순서: 배경 → 별 → 철문(닫힘·살짝·활짝) → 안개 → 모닥불 빛·불티 → 캐릭터(둘레 빛) → 반딧불이 → 확정 반짝이
//       → 문이 열릴수록 어두워지는 가장자리 → 들어갈 때 검게 덮기
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../infrastructure/lobby/lobby_art.dart';
import 'lobby_hotspots.dart';
import 'lobby_scene.dart';

/// 그림(1280x720)을 화면 가운데에 비율 그대로 맞춰요.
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

class LobbyPainter extends CustomPainter {
  LobbyPainter(this.scene, this.art, {this.ambience = true});
  final LobbyScene scene;
  final LobbyImages? art;

  /// 안개·반딧불이 연출(설정 창에서 끌 수 있어요, 12/23)
  final bool ambience;

  static final Paint _pix = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  static const _gold = Color(0xFFFFC75A), _goldSoft = Color(0xFFFFF6D2);
  static const _iron0 = Color(0xFF0B0A18), _iron1 = Color(0xFF28263F), _iron2 = Color(0xFF413F5F);

  // 별 28개(HTML과 같은 자리 계산)
  static final List<(double, double, double, double, double, Color)> _stars = [
    for (var i = 0; i < 28; i++)
      (
        24.0 + (i * 97) % (lobbyW - 48),
        18.0 + (i * 53) % 124,
        i * 0.77,
        0.7 + (i % 5) * 0.28,
        i % 6 == 0 ? 3.0 : 2.0,
        i % 4 == 0 ? const Color(0xFFCFD3FF) : const Color(0xFFFFF8DC),
      )
  ];

  static const List<(double, double, double, double, double, double, Color)> _fireflies = [
    (175, 455, 38, 22, 0.42, 0.1, Color(0xFFFFC75A)),
    (365, 490, 42, 18, 0.36, 1.8, Color(0xFFFFE596)),
    (715, 475, 34, 24, 0.48, 3.1, Color(0xFF7FE8D8)),
    (1120, 440, 40, 20, 0.33, 4.5, Color(0xFF5CE1E6)),
    (880, 430, 36, 18, 0.39, 5.7, Color(0xFFFFC75A)),
  ];

  static const List<(double, double, double, double, double, Color)> _orbSparkles = [
    (-0.9, 24, 0.0, 0.72, 3, Color(0xFF5CE1E6)),
    (0.4, 31, 0.25, 0.61, 4, Color(0xFFCFD3FF)),
    (-2.2, 28, 0.52, 0.85, 3, Color(0xFF7FE8D8)),
    (1.7, 22, 0.76, 0.67, 3, Color(0xFFE2FEFF)),
    (-1.5, 37, 0.14, 0.54, 4, Color(0xFF7FE8D8)),
    (2.7, 29, 0.39, 0.78, 3, Color(0xFF5CE1E6)),
    (-0.2, 19, 0.66, 0.92, 3, Color(0xFFFFFFFF)),
    (0.9, 35, 0.89, 0.58, 3, Color(0xFFCFD3FF)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF05040A));
    final l = LobbyLayout(size);
    canvas.save();
    canvas.translate(l.offset.dx, l.offset.dy);
    canvas.scale(l.scale);
    canvas.clipRect(const Rect.fromLTWH(0, 0, lobbyW, lobbyH));
    _scene(canvas);
    canvas.restore();
  }

  void _scene(Canvas canvas) {
    final s = scene, t = s.t;
    canvas.save();
    final z = s.zoom;
    if (z > 1.001) {
      const focusY = (LobbyGate.peakY + LobbyGate.botY) * 0.52;
      canvas.translate(LobbyGate.mid, focusY);
      canvas.scale(z);
      canvas.translate(-LobbyGate.mid, -focusY);
    }
    final bg = art?.background;
    if (bg != null) {
      canvas.drawImageRect(bg, Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble()),
          const Rect.fromLTWH(0, 0, lobbyW, lobbyH), _pix);
    } else {
      canvas.drawRect(const Rect.fromLTWH(0, 0, lobbyW, lobbyH), Paint()..color = const Color(0xFF0F0D1B));
    }
    // 반짝이는 별
    for (final st in _stars) {
      final tw = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * st.$4 + st.$3));
      canvas.drawRect(Rect.fromLTWH(st.$1, st.$2, st.$5, st.$5), Paint()..color = st.$6.withValues(alpha: tw * 0.78));
    }
    _gate(canvas, s.gateProg, s.selectedId == 'gate' && !s.busy);
    // 문과 묘비 앞을 지나가는 옅은 안개
    for (var m = 0; ambience && m < 4; m++) {
      final drift = ((t * (10 + m * 3.5) + m * 320) % (lobbyW + 340)) - 170;
      final my = 398.0 + (m % 2) * 34;
      canvas.drawRect(
          Rect.fromLTWH(drift - 190, my - 42, 380, 84),
          Paint()
            ..shader = const RadialGradient(colors: [Color(0x168291C3), Color(0x008291C3)], stops: [0.065, 1])
                .createShader(Rect.fromCircle(center: Offset(drift, my), radius: 185)));
    }
    // 모닥불 빛(누르면 더 밝게)과 오르는 불티
    final fp = 0.5 + 0.5 * math.sin(t * 7.2) * 0.65 + math.cos(t * 15.1) * 0.2;
    _glow(canvas, const Offset(640, 578), 118 + fp * 18 + s.fireFlare * 26,
        math.min(0.28, 0.14 + fp * 0.08 + s.fireFlare * 0.06), const Color(0xFFFFA541));
    for (var i = 0; i < 8; i++) {
      final ep = (t * 0.50 + i * 0.145) % 1;
      final ex = LobbyFire.center.dx + math.sin(t * 2.2 + i * 1.9) * 24;
      final ey = 548 - ep * 98;
      final sz = ep > 0.72 ? 2.0 : 3.0;
      canvas.drawRect(Rect.fromLTWH(ex.roundToDouble(), ey.roundToDouble(), sz, sz),
          Paint()..color = ep < 0.36 ? _goldSoft : const Color(0xFFFF9A3C));
    }
    for (final p in s.flareSparks) {
      final norm = p.life / p.maxLife;
      final tw = 0.75 + 0.25 * math.sin(t * 18 + p.sway);
      canvas.drawRect(Rect.fromLTWH(p.x.roundToDouble(), p.y.roundToDouble(), p.size, p.size),
          Paint()..color = p.color.withValues(alpha: math.max(0, (1 - norm * norm) * tw)));
    }
    for (final sp in lobbySprites) {
      _sprite(canvas, sp);
    }
    // 느리게 떠다니는 반딧불이
    for (final f in ambience ? _fireflies : const <(double, double, double, double, double, double, Color)>[]) {
      final fx = f.$1 + math.sin(t * f.$5 + f.$6) * f.$3;
      final fy = f.$2 + math.cos(t * f.$5 * 1.25 + f.$6) * f.$4;
      final g = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 2.3 + f.$6));
      canvas.drawRect(Rect.fromLTWH(fx.roundToDouble(), fy.roundToDouble(), 3, 3),
          Paint()..color = f.$7.withValues(alpha: g * 0.85));
    }
    for (final p in s.confirmSparks) {
      _sparkle(canvas, p.x, p.y, p.size, p.color, math.max(0, 1 - p.life / p.maxLife));
    }
    canvas.restore();

    // 문이 열릴수록 가장자리가 어두워지고, 들어갈 때는 검게 덮어요.
    final fade = s.fadeDark;
    final dark = s.busy ? math.max(fade, math.min(1.0, s.gateProg * 0.34)) : math.min(0.32, s.gateProg * 0.72);
    if (dark > 0.005) {
      canvas.drawRect(
          const Rect.fromLTWH(0, 0, lobbyW, lobbyH),
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, (((LobbyGate.peakY + LobbyGate.botY) * 0.52) / lobbyH) * 2 - 1),
              radius: 0.9,
              colors: [
                const Color(0xFF05040A).withValues(alpha: math.min(1, dark * 0.58)),
                const Color(0xFF0B0A18).withValues(alpha: math.min(1, dark * 0.92)),
                const Color(0xFF000000).withValues(alpha: math.min(1, dark * 1.18)),
              ],
              stops: const [0.1, 0.55, 1],
            ).createShader(const Rect.fromLTWH(0, 0, lobbyW, lobbyH)));
    }
    if (fade > 0.005) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, lobbyW, lobbyH),
          Paint()..color = Color.fromRGBO(0, 0, 0, math.min(1, fade * fade * 1.08)));
    }
  }

  void _sprite(Canvas canvas, LobbySprite sp) {
    final s = scene, t = s.t;
    final img = art?.sprites[sp.id];
    final sel = s.selectedId == sp.id && !s.busy;
    final confirmed = s.confirmedId == sp.id;
    final bounceY = sp.isHero && s.bounce[sp.id]! > 0.001 ? -math.sin(s.bounce[sp.id]! * math.pi) * 14 : 0.0;
    final bob = math.sin(t * 2.25 + s.phase[sp.id]!) * 2.0;
    if (confirmed && !s.busy) {
      // 출전 확정한 캐릭터 발밑의 금빛 고리
      final pulse = 0.78 + 0.22 * math.sin(t * 3.8);
      canvas.drawOval(
          Rect.fromCenter(center: Offset(sp.cx, sp.botY - 12), width: sp.w * 0.84, height: 24),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = _gold.withValues(alpha: 0.55 * pulse));
    }
    canvas.save();
    canvas.translate(sp.cx, sp.botY + bob + bounceY);
    canvas.scale(s.scale[sp.id]!);
    canvas.translate(-sp.cx, -sp.botY);
    final a = art;
    if (img == null || a == null) {
      canvas.drawRect(sp.rect.deflate(sp.w * 0.18), Paint()..color = const Color(0x553A3560));
    } else {
      const pad = LobbyImages.pad;
      if (sel || confirmed) {
        final o = a.outer[sp.id];
        if (o != null) canvas.drawImage(o, Offset(sp.x - pad, sp.y - pad), _pix);
        final i = a.inner[sp.id];
        if (sel && i != null) canvas.drawImage(i, Offset(sp.x - pad, sp.y - pad), _pix);
      }
      canvas.drawImage(img, Offset(sp.x, sp.y), _pix);
    }
    if (sp.id == 'raven') {
      // 까마귀 상인의 등불과 푸른 영혼 구슬이 숨 쉬듯 빛나고, 십자 반짝이가 올라가요.
      final lp = 0.5 + 0.5 * math.sin(t * 5.2), op = 0.5 + 0.5 * math.sin(t * 3.1 + 1.0);
      final orb = Offset(sp.x + sp.w * 0.60, sp.y + sp.h * 0.54);
      _glow(canvas, Offset(sp.x + sp.w * 0.27, sp.y + sp.h * 0.44), 34 + lp * 8, 0.20 + lp * 0.12,
          const Color(0xFFFFCD5F));
      _glow(canvas, orb, 44 + op * 12, 0.24 + op * 0.16, const Color(0xFF5CE1E6));
      _glow(canvas, orb, 22 + op * 6, 0.22 + op * 0.14, const Color(0xFFCFD3FF));
      for (var i = 0; i < _orbSparkles.length; i++) {
        final o = _orbSparkles[i];
        final cycle = (t * o.$4 + o.$3) % 1;
        final alpha = math.sin(cycle * math.pi);
        final x = orb.dx + math.cos(o.$1) * o.$2 + math.sin(t * 2.1 + i * 1.4) * 3;
        final y = orb.dy + math.sin(o.$1) * o.$2 * 0.72 - cycle * 24;
        _sparkle(canvas, x, y, alpha > 0.72 ? o.$5 : math.max(2, o.$5 - 1), o.$6, alpha * 0.95);
      }
    }
    canvas.restore();
  }

  /// 묘지 철문: 양쪽 문짝이 [p](0 닫힘, 0.44 살짝, 1 활짝)만큼 열려요.
  void _gate(Canvas canvas, double p, bool active) {
    const g = LobbyGate.left, r = LobbyGate.right, mid = LobbyGate.mid;
    const peak = LobbyGate.peakY, spring = LobbyGate.springY, bot = LobbyGate.botY;
    const rx = LobbyGate.rx, ry = LobbyGate.ry;
    final arch = LobbyGate.archPath();
    canvas.save();
    canvas.clipPath(arch);
    canvas.drawRect(const Rect.fromLTRB(g, peak, r, bot), Paint()..color = const Color(0xFF05040A));
    if (p > 0.02) {
      canvas.drawRect(
          const Rect.fromLTRB(g, peak, r, bot),
          Paint()
            ..shader = RadialGradient(colors: [
              Color.fromRGBO(0, 0, 0, math.min(1, 0.55 + p * 0.45)),
              Color.fromRGBO(5, 4, 10, math.min(0.96, 0.45 + p * 0.50)),
              const Color.fromRGBO(11, 10, 24, 0.35),
            ], stops: const [
              0,
              0.65,
              1
            ]).createShader(Rect.fromCircle(center: const Offset(mid, (peak + bot) * 0.55), radius: rx * 1.15)));
    }
    final cosA = math.cos(p * 1.42);
    void fill(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = c);
    for (final side in const [-1, 1]) {
      final hinge = side == -1 ? g : r;
      final dir = -side;
      final wingW = math.max(0, ((rx - 3) * cosA).roundToDouble()).toDouble();
      final xMin = dir == 1 ? hinge : hinge - wingW;
      for (final cy in const [250.0, 326.0, 396.0]) {
        fill(xMin, cy - 2, wingW, 11, _iron0);
        fill(xMin, cy, wingW, 7, _iron1);
        fill(xMin, cy, wingW, 2, _iron2);
        if (wingW > 20) {
          final c = cy == 396 ? const Color(0xFF3A4A42) : const Color(0xFF4A3A3D);
          fill(xMin + (wingW * 0.25).roundToDouble(), cy + 3, 5, 3, c);
          fill(xMin + (wingW * 0.68).roundToDouble(), cy + 2, 4, 3, c);
        }
      }
      for (var i = 0; i < 6; i++) {
        final frac = (i + 0.55) / 6;
        final bx = (hinge + dir * (frac * (rx - 6) * cosA)).roundToDouble();
        final dx = (bx - mid) / rx;
        final archTop = dx * dx < 1 ? (spring - ry * math.sqrt(math.max(0, 1 - dx * dx))).roundToDouble() : spring;
        final tip = math.min(spring - 12, archTop + 14);
        fill(bx - 5, tip + 10, 10, bot - (tip + 10), _iron0);
        fill(bx - 3, tip + 10, 6, bot - (tip + 10), _iron1);
        fill(side == -1 ? bx + 1 : bx - 3, tip + 12, 2, bot - (tip + 14), _iron2);
        final fleck = i.isEven ? const Color(0xFF3B4B43) : const Color(0xFF4B3735);
        fill(bx - 2, 376.0 + (i % 3) * 10, 3, 4, fleck);
        if (i % 3 == 1) fill(bx - 1, 260.0 + (i % 2) * 12, 2, 5, fleck);
        for (final y in const [253.0, 329.0, 399.0]) {
          fill(bx - 1, y, 2, 2, const Color(0xFF525075));
        }
        fill(bx - 5, tip + 5, 10, 6, _iron0);
        fill(bx - 3, tip + 1, 6, 5, _iron0);
        fill(bx - 1, tip - 3, 2, 5, _iron0);
        fill(bx - 3, tip + 5, 6, 5, _iron1);
        fill(bx - 2, tip + 2, 4, 4, _iron1);
        fill(bx - 1, tip - 1, 2, 5, const Color(0xFF4F4E73));
        fill(bx - 2, tip + 6, 2, 2, const Color(0xFF4F4E73));
      }
      if (wingW > 8) {
        final stile = dir == 1 ? hinge + wingW - 5 : hinge - wingW;
        fill(stile - 1, peak + 10, 7, bot - peak, _iron0);
        fill(stile, peak + 12, 5, bot - peak, _iron1);
        fill(dir == 1 ? stile + 3 : stile, peak + 14, 2, bot - peak, _iron2);
      }
    }
    if (p < 0.25) {
      // 닫혔을 때 가운데 자물쇠판과 금빛 열쇠 구멍
      final a = math.max(0.0, 1 - p * 4);
      Color k(Color c) => c.withValues(alpha: a);
      fill(mid - 16, 306, 32, 38, k(_iron0));
      fill(mid - 13, 309, 26, 32, k(_iron1));
      fill(mid - 13, 309, 26, 2, k(_iron2));
      fill(mid - 13, 309, 2, 32, k(_iron2));
      fill(mid - 4, 318, 8, 13, k(_iron0));
      fill(mid - 2, 320, 4, 6, k(_gold));
      fill(mid - 1, 326, 2, 3, k(_gold));
    }
    canvas.drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = const Color.fromRGBO(7, 6, 17, 0.72));
    canvas.restore();
    if (active) {
      canvas.drawPath(
          arch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = _gold);
      canvas.drawPath(
          arch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _goldSoft);
    }
  }

  /// 부드럽게 퍼지는 빛(더하기 섞기)
  static void _glow(Canvas canvas, Offset c, double radius, double alpha, Color color) {
    canvas.drawCircle(
        c,
        radius,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.36),
            color.withValues(alpha: 0),
          ], stops: const [
            0,
            0.5,
            1
          ]).createShader(Rect.fromCircle(center: c, radius: radius)));
  }

  /// 도트 십자 반짝이(+)
  static void _sparkle(Canvas canvas, double x, double y, double arm, Color color, double alpha) {
    if (alpha <= 0.04) return;
    final px = x.roundToDouble(), py = y.roundToDouble();
    final p = Paint()..color = color.withValues(alpha: alpha);
    canvas.drawRect(Rect.fromLTWH(px - 1, py - arm, 2, arm * 2 + 1), p);
    canvas.drawRect(Rect.fromLTWH(px - arm, py - 1, arm * 2 + 1, 2), p);
    canvas.drawRect(Rect.fromLTWH(px - 1, py - 1, 2, 2), Paint()..color = Color.fromRGBO(255, 255, 255, alpha));
  }

  @override
  bool shouldRepaint(covariant LobbyPainter oldDelegate) => true;
}
