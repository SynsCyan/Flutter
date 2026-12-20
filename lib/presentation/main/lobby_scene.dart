// presentation 계층: 메인 화면(로비)의 움직이는 상태
//
// 잼민이 로비 HTML의 움직임을 그대로 옮겼어요.
// - 누를 곳마다 용수철처럼 튀어나오는 크기·높이(stepSprings)
// - 가운데 철문: 닫힘 → 열림(0.78초) → 검게 덮임(0.72초) → 지하묘지(게임) 입장
// - 모닥불 불티, 까마귀 상인 구슬에서 오르는 영혼 불빛
import 'dart:math' as math;
import 'dart:ui';

import 'lobby_hotspots.dart';

enum GateState { closed, opening, dithering, entered }

class HotspotSpring {
  double scale = 1, scaleVel = 0, y = 0, yVel = 0, alpha = 0;
}

class Ember {
  double x = 0, y = 0, vy = 0, swayAmp = 0, swayFreq = 0, phase = 0, life = 0, maxLife = 1, size = 4;
  bool gold = true;
}

class Wisp {
  double x = 0, y = 0, phase = 0, life = 0, size = 4;
}

class LobbyScene {
  LobbyScene({int seed = 7}) : _rng = math.Random(seed) {
    for (final h in lobbyHotspots) {
      springs[h.id] = HotspotSpring();
    }
    for (var i = 0; i < 24; i++) {
      embers.add(_ember(_rng.nextDouble()));
    }
    for (var i = 0; i < 8; i++) {
      wisps.add(Wisp()
        ..x = orb.dx + (_rng.nextDouble() - 0.5) * 26
        ..y = orb.dy + 1 - _rng.nextDouble() * 48
        ..phase = _rng.nextDouble() * math.pi * 2
        ..life = _rng.nextDouble()
        ..size = _rng.nextDouble() > 0.5 ? 4 : 3);
    }
  }

  final math.Random _rng;
  double t = 0;
  final Map<String, HotspotSpring> springs = {};
  final List<Ember> embers = [];
  final List<Wisp> wisps = [];
  static const Offset orb = Offset(1097, 409);

  String? selectedId;
  GateState gate = GateState.closed;
  double gateOpen = 0, gateTimer = 0, dither = 0;

  LobbyHotspot? get selected => selectedId == null ? null : lobbyHotspots.firstWhere((h) => h.id == selectedId);

  Ember _ember(double progress) => Ember()
    ..x = 640 + (_rng.nextDouble() - 0.5) * 86
    ..y = 575 - progress * 190
    ..vy = 28 + _rng.nextDouble() * 44
    ..swayAmp = 6 + _rng.nextDouble() * 14
    ..swayFreq = 1.8 + _rng.nextDouble() * 2.5
    ..phase = _rng.nextDouble() * math.pi * 2
    ..life = progress
    ..maxLife = 1.5 + _rng.nextDouble() * 1.9
    ..size = _rng.nextDouble() > 0.65 ? 6 : 4
    ..gold = _rng.nextDouble() > 0.4;

  /// 그림 좌표 [px]에 있는 누를 곳
  LobbyHotspot? hitTest(Offset px) {
    for (final h in lobbyHotspots) {
      if (h.contains(px)) return h;
    }
    return null;
  }

  void select(String id) {
    selectedId = id;
    springs[id]!
      ..scaleVel += 1.45
      ..yVel -= 85;
  }

  void bump(String id) {
    springs[id]!
      ..scaleVel += 2.1
      ..yVel -= 115;
  }

  void clear() => selectedId = null;

  void openGate() {
    if (gate != GateState.closed) return;
    gate = GateState.opening;
    gateTimer = 0;
    gateOpen = 0;
    dither = 0;
    selectedId = null;
  }

  /// [dt]초만큼 움직여요. 문이 다 덮여서 들어갈 때가 되면 true를 돌려줘요(한 번만).
  bool update(double dt) {
    final d = math.min(0.05, dt);
    t += dt;
    var entered = false;
    if (gate == GateState.opening) {
      gateTimer += d;
      final s = math.min(1.0, gateTimer / 0.85);
      gateOpen = 1 - math.pow(1 - s, 3).toDouble();
      if (gateTimer >= 0.78) {
        gate = GateState.dithering;
        gateTimer = 0;
      }
    } else if (gate == GateState.dithering) {
      gateTimer += d;
      gateOpen = math.min(1, gateOpen + d * 0.6);
      dither = math.min(1, gateTimer / 0.72);
      if (dither >= 1) {
        gate = GateState.entered;
        entered = true;
      }
    }
    for (final h in lobbyHotspots) {
      final st = springs[h.id]!;
      final sel = selectedId == h.id;
      final targetScale = sel ? h.scaleTarget : 1.0;
      final targetY = sel ? h.yTarget : 0.0;
      final targetAlpha = sel ? 1.0 : 0.0;
      st.scaleVel += ((targetScale - st.scale) * 210 - st.scaleVel * 16) * d;
      st.scale += st.scaleVel * d;
      st.yVel += ((targetY - st.y) * 210 - st.yVel * 16) * d;
      st.y += st.yVel * d;
      st.alpha += (targetAlpha - st.alpha) * math.min(1, d * 14);
      if ((targetAlpha - st.alpha).abs() < 0.01) st.alpha = targetAlpha;
    }
    for (var i = 0; i < embers.length; i++) {
      final e = embers[i];
      e.life += d;
      if (e.life >= e.maxLife) {
        embers[i] = _ember(0);
        continue;
      }
      e.y -= e.vy * d;
    }
    for (final w in wisps) {
      w.life += d * 0.48;
      if (w.life >= 1) {
        w.life = 0;
        w.x = orb.dx + (_rng.nextDouble() - 0.5) * 28;
        w.y = orb.dy + 4;
      }
    }
    return entered;
  }
}
