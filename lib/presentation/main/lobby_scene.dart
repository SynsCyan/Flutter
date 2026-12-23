// presentation 계층: 메인 화면(로비)의 움직이는 상태
//
// 12/20 밤 잼민이 최종 로비 HTML의 움직임을 옮겼어요.
// - 캐릭터: 한 번 누르면 고르기(1.10배로 커지고 둘레 빛), 다시 누르면 출전 확정(통통 튀며 금빛 반짝이)
// - 철문: 닫힘 → 한 번 누르면 살짝 열림 → 한 번 더 누르면 활짝 열리며 화면이 문으로 다가가고 검게 덮여요(1.35초)
// - 모닥불: 누르면 불티가 확 날려요 / 별·안개·반딧불이·까마귀 구슬 반짝이
import 'dart:math' as math;
import 'dart:ui';

import 'lobby_hotspots.dart';

enum GateState { closed, half, starting, started }

class Spark {
  Spark(this.x, this.y, this.vx, this.vy, this.maxLife, this.size, this.color, this.sway);
  double x, y, vx, vy, life = 0;
  final double maxLife, size, sway;
  final Color color;
}

class LobbyScene {
  LobbyScene({int seed = 7}) : _rng = math.Random(seed) {
    for (final s in lobbySprites) {
      scale[s.id] = 1;
      bounce[s.id] = 0;
      phase[s.id] = _rng.nextDouble() * math.pi * 2;
    }
  }

  final math.Random _rng;
  double t = 0;
  final Map<String, double> scale = {}, bounce = {}, phase = {};

  /// 지금 고른 것: 캐릭터 id, 'raven', 'gate' 중 하나
  String? selectedId;

  /// 출전을 확정한 캐릭터
  String? confirmedId = 'retriever';

  GateState gate = GateState.closed;
  double gateProg = 0, startTime = 0, fireFlare = 0;
  final List<Spark> flareSparks = [], confirmSparks = [];

  /// 문이 열리며 다가가는 정도(1 → 2.45배)와 검게 덮이는 정도(0 → 1)
  double get zoom {
    if (gate == GateState.started) return 2.45;
    if (gate != GateState.starting) return 1;
    final p = math.min(1.0, startTime / 1.35);
    return 1 + p * p * (3 - 2 * p) * 1.45;
  }

  double get fadeDark {
    if (gate == GateState.started) return 1;
    if (gate != GateState.starting) return 0;
    final p = math.min(1.0, startTime / 1.35);
    return math.max(0, (p - 0.35) / 0.65);
  }

  bool get busy => gate == GateState.starting || gate == GateState.started;

  /// 그림 좌표 [p]에 있는 것. [alphaAt]은 그림의 그 점이 비었는지 알려 줘요(그림을 못 읽었으면 null).
  String? hitTest(Offset p, {bool Function(String id, int x, int y)? alphaAt}) {
    if (busy) return null;
    for (final s in lobbySprites.reversed) {
      final sc = scale[s.id] ?? 1;
      final ox = s.cx + (p.dx - s.cx) / sc, oy = s.botY + (p.dy - s.botY) / sc;
      final lx = (ox - s.x).floor(), ly = (oy - s.y).floor();
      if (lx < 0 || ly < 0 || lx >= s.w || ly >= s.h) continue;
      if (alphaAt != null) {
        if (alphaAt(s.id, lx, ly)) return s.id;
      } else if (s.rect.deflate(s.w * 0.18).contains(Offset(ox, oy))) {
        return s.id; // 그림을 아직 못 읽었으면 가운데 네모로 봐요.
      }
    }
    if (LobbyFire.contains(p)) return 'fire';
    if (LobbyGate.contains(p)) return 'gate';
    return null;
  }

  void select(String id) {
    if (gate == GateState.half && id != 'gate') gate = GateState.closed;
    selectedId = id;
  }

  void clear() {
    selectedId = null;
    if (gate == GateState.half) gate = GateState.closed;
  }

  void confirm(String id) {
    confirmedId = id;
    bounce[id] = 1;
    final s = lobbySprite(id);
    for (var i = 0; i < 12; i++) {
      final a = math.pi * 2 * i / 12 + (_rng.nextDouble() - 0.5) * 0.25;
      final dist = 42 + _rng.nextDouble() * 44;
      confirmSparks.add(Spark(
        s.cx + math.cos(a) * dist * 0.65,
        s.y + s.h * 0.45 + math.sin(a) * dist * 0.72,
        math.cos(a) * (24 + _rng.nextDouble() * 26),
        math.sin(a) * (20 + _rng.nextDouble() * 20) - 22,
        0.65 + _rng.nextDouble() * 0.35,
        _rng.nextDouble() > 0.4 ? 4 : 3,
        i.isEven ? const Color(0xFFFFC75A) : const Color(0xFFFFF6D2),
        0,
      ));
    }
  }

  /// 철문을 눌렀어요: 닫힘이면 살짝 열고, 살짝 열렸으면 들어가요.
  void tapGate() {
    if (gate == GateState.closed) {
      gate = GateState.half;
      selectedId = 'gate';
    } else if (gate == GateState.half) {
      start();
    }
  }

  void start() {
    if (busy) return;
    gate = GateState.starting;
    startTime = 0;
    selectedId = 'gate';
  }

  /// 게임에서 돌아오면 문을 닫아 둬요.
  void reset() {
    gate = GateState.closed;
    gateProg = 0;
    startTime = 0;
    selectedId = null;
  }

  void flare() {
    fireFlare = math.min(1, fireFlare + 0.65);
    const colors = [Color(0xFFFFF6D2), Color(0xFFFFC75A), Color(0xFFFF9A3C), Color(0xFFFF8A33)];
    for (var i = 0; i < 24; i++) {
      final a = -math.pi * 0.5 + (_rng.nextDouble() - 0.5) * 1.35;
      final sp = 55 + _rng.nextDouble() * 145;
      flareSparks.add(Spark(
        LobbyFire.center.dx + (_rng.nextDouble() - 0.5) * 34,
        LobbyFire.center.dy - 6 - _rng.nextDouble() * 20,
        math.cos(a) * sp,
        math.sin(a) * sp,
        0.9 + _rng.nextDouble() * 1.0,
        _rng.nextDouble() > 0.55 ? 4 : 3,
        colors[_rng.nextInt(colors.length)],
        _rng.nextDouble() * math.pi * 2,
      ));
    }
    if (flareSparks.length > 96) flareSparks.removeRange(0, flareSparks.length - 96);
  }

  /// [dt]초만큼 움직여요. 문이 다 덮여서 들어갈 때가 되면 true를 돌려줘요(한 번만).
  bool update(double dt) {
    final d = math.min(0.05, dt);
    t += d;
    var entered = false;
    if (fireFlare > 0.001) {
      fireFlare *= math.exp(-d * 2.1);
      if (fireFlare < 0.005) fireFlare = 0;
    }
    final target = switch (gate) {
      GateState.closed => 0.0,
      GateState.half => 0.44,
      _ => 1.0,
    };
    gateProg += (target - gateProg) * math.min(1, d * (gate == GateState.starting ? 4.5 : 6.0));
    if ((target - gateProg).abs() < 0.004) gateProg = target;
    if (gate == GateState.starting) {
      startTime += d;
      if (startTime >= 1.35) {
        gate = GateState.started;
        entered = true;
      }
    }
    for (final s in lobbySprites) {
      final sel = selectedId == s.id && !busy;
      final targetScale = sel ? 1.10 : (confirmedId == s.id ? 1.03 : 1.0);
      scale[s.id] = scale[s.id]! + (targetScale - scale[s.id]!) * math.min(1, d * 12);
      if (bounce[s.id]! > 0.001) bounce[s.id] = math.max(0, bounce[s.id]! - d * 2.6);
    }
    for (final p in List.of(flareSparks)) {
      p.life += d;
      if (p.life >= p.maxLife) {
        flareSparks.remove(p);
        continue;
      }
      p.x += (p.vx + math.sin(t * 4.2 + p.sway) * 18) * d;
      p.y += p.vy * d;
      p.vx *= math.pow(0.88, d * 6);
      p.vy *= math.pow(0.92, d * 6);
      p.vy -= 12 * d;
    }
    for (final p in List.of(confirmSparks)) {
      p.life += d;
      if (p.life >= p.maxLife) {
        confirmSparks.remove(p);
        continue;
      }
      p.x += p.vx * d;
      p.y += p.vy * d;
    }
    return entered;
  }
}
