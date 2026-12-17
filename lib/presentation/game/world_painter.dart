// presentation 계층: 게임 화면 그리기 (임시 색 블록)
//
// FloorRun의 상태를 읽어서 320×180 화면에 그려요.
// 순서: 방 타일 → 바닥 물건 → 적 → 리트리버 → 어둠(등불 구멍) → 위쪽 정보(HUD)
// 진짜 도트 그림이 나오면 drawRect 자리를 그림(Sprite)으로 바꾸면 돼요.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle, TextDirection;

import '../../application/game/floor_run.dart';
import '../../domain/game/enemy.dart';
import '../../domain/game/geometry.dart';
import '../../domain/game/room_layout.dart';
import '../../domain/game/tuning.dart';
import 'palette.dart';

class WorldPainter {
  WorldPainter._();

  /// 방이 화면보다 작으면 가운데에, 크면(보스방) 주인공을 따라가요.
  static Vec cameraOffset(FloorRun run) {
    double axis(double roomPx, double screenPx, double playerPx) {
      if (roomPx <= screenPx) return (screenPx - roomPx) / 2;
      return -(playerPx - screenPx / 2).clamp(0, roomPx - screenPx).toDouble();
    }

    final l = run.layout;
    return Vec(
      axis(l.pixelWidth, screenWidth, run.player.pos.x),
      axis(l.pixelHeight, screenHeight, run.player.pos.y),
    );
  }

  static void paint(Canvas canvas, FloorRun run) {
    final t = run.elapsed;
    canvas.drawRect(const Rect.fromLTWH(0, 0, screenWidth, screenHeight),
        Paint()..color = WickColors.night);
    final cam = cameraOffset(run);
    canvas.save();
    canvas.translate(cam.x.roundToDouble(), cam.y.roundToDouble());
    _tiles(canvas, run);
    _pedestal(canvas, run);
    _altarAndStairs(canvas, run, t);
    for (final w in run.puddles) {
      if (!run.isVisible(w.pos)) continue;
      canvas.drawOval(Rect.fromCenter(center: _o(w.pos), width: 13, height: 9),
          Paint()..color = WickColors.wax);
    }
    for (final d in run.drops) {
      if (!run.isVisible(d.pos)) continue;
      final c = switch (d.kind) {
        DropKind.oil => WickColors.oil,
        DropKind.ash => WickColors.ash,
        DropKind.soulShard => WickColors.soul,
      };
      final bob = math.sin(t * 6 + d.pos.x) * 1;
      canvas.drawRect(Rect.fromCenter(center: _o(d.pos + Vec(0, bob)), width: 5, height: 5),
          Paint()..color = c);
    }
    for (final e in run.enemies) {
      if (!run.isVisible(e.pos, margin: e.radius)) continue; // 빛 밖의 적은 안 보여요
      _enemy(canvas, e, t);
    }
    _player(canvas, run, t);
    for (final p in run.projectiles) {
      canvas.drawCircle(_o(p.pos), 2.5, Paint()..color = WickColors.flame);
      canvas.drawCircle(_o(p.pos), 1.2, Paint()..color = WickColors.text);
    }
    canvas.restore();

    if (run.room.type.isDark) _darkness(canvas, run, cam, t);

    canvas.save();
    canvas.translate(cam.x.roundToDouble(), cam.y.roundToDouble());
    for (final ft in run.texts) {
      _text(canvas, ft.text, _o(ft.pos), 7, WickColors.text, center: true,
          alpha: ft.ttl.clamp(0, 1).toDouble());
    }
    canvas.restore();
    _hud(canvas, run);
  }

  static Offset _o(Vec v) => Offset(v.x, v.y);

  static void _tiles(Canvas canvas, FloorRun run) {
    final l = run.layout;
    final lit = !run.room.type.isDark;
    for (var y = 0; y < l.height; y++) {
      for (var x = 0; x < l.width; x++) {
        final r = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
        switch (l.tileAt(x, y)) {
          case Tile.floor:
          case Tile.pedestal:
            canvas.drawRect(r, Paint()
              ..color = lit ? WickColors.floorLit : ((x + y).isEven ? WickColors.floorA : WickColors.floorB));
          case Tile.wall:
            canvas.drawRect(r, Paint()..color = WickColors.wall);
            canvas.drawRect(Rect.fromLTWH(r.left, r.top, tileSize, 4),
                Paint()..color = WickColors.wallTop);
          case Tile.grave:
            canvas.drawRect(r, Paint()..color = (x + y).isEven ? WickColors.floorA : WickColors.floorB);
            canvas.drawRRect(
                RRect.fromRectAndCorners(Rect.fromLTWH(r.left + 3, r.top + 2, 10, 13),
                    topLeft: const Radius.circular(5), topRight: const Radius.circular(5)),
                Paint()..color = WickColors.grave);
            canvas.drawRect(Rect.fromLTWH(r.left + 3, r.top + 12, 10, 3),
                Paint()..color = WickColors.graveDark);
          case Tile.door:
            canvas.drawRect(r, Paint()..color = run.doorsOpen ? WickColors.doorOpen : WickColors.doorClosed);
            if (!run.doorsOpen) {
              canvas.drawRect(r.deflate(4), Paint()..color = const Color(0xFF5A3420));
            }
        }
      }
    }
  }

  static void _pedestal(Canvas canvas, FloorRun run) {
    final p = run.pedestalPos;
    if (p == null) return;
    canvas.drawRect(Rect.fromCenter(center: _o(p + const Vec(0, 3)), width: 14, height: 8),
        Paint()..color = WickColors.pedestal);
    final w = run.pedestalWeapon;
    if (w != null) {
      final len = w.isTwoHanded ? 14.0 : 9.0;
      canvas.drawRect(Rect.fromCenter(center: _o(p - Vec(0, len / 2 - 1)), width: 2, height: len),
          Paint()..color = const Color(0xFFD8DCE6));
      canvas.drawRect(Rect.fromCenter(center: _o(p - const Vec(0, 0)), width: 6, height: 2),
          Paint()..color = WickColors.retrieverDark);
      _text(canvas, w.koreanName, _o(p + const Vec(0, 12)), 6, WickColors.text, center: true);
    }
  }

  static void _altarAndStairs(Canvas canvas, FloorRun run, double t) {
    final a = run.altarPos;
    if (a != null) {
      canvas.drawRect(Rect.fromCenter(center: _o(a + const Vec(0, 4)), width: 24, height: 14),
          Paint()..color = WickColors.altarStone);
      final used = run.altar?.rewardTaken != null;
      final flick = 1 + math.sin(t * 9) * 0.15;
      canvas.drawOval(Rect.fromCenter(center: _o(a - const Vec(0, 7)), width: 7 * flick, height: 10 * flick),
          Paint()..color = used ? WickColors.ash : WickColors.flame);
    }
    final s = run.stairsPos;
    if (s != null) {
      for (var i = 0; i < 4; i++) {
        canvas.drawRect(Rect.fromCenter(center: _o(s + Vec(0, i * 3.0 - 4)), width: 14 - i * 2.5, height: 3),
            Paint()..color = Color.lerp(WickColors.wallTop, WickColors.night, i / 3)!);
      }
    }
  }

  static void _enemy(Canvas canvas, Enemy e, double t) {
    final c = _o(e.pos);
    final size = e.radius * 2 + 2;
    var color = switch (e.kind) {
      EnemyKind.sootRat => WickColors.rat,
      EnemyKind.waxBlob => WickColors.blob,
      EnemyKind.sootRatKing => WickColors.ratKing,
    };
    if (e.hurtFlash > 0) color = WickColors.text;
    final squash = e.state == EnemyState.crouch ? 0.75 : 1.0;
    final rect = Rect.fromCenter(center: c + Offset(0, size * (1 - squash) / 2), width: size, height: size * squash);
    if (e.kind == EnemyKind.waxBlob) {
      canvas.drawOval(rect, Paint()..color = color);
    } else {
      canvas.drawRect(rect, Paint()..color = color);
    }
    // 눈 두 개
    final eye = e.kind.isBoss ? 2.0 : 1.0;
    canvas.drawRect(Rect.fromCenter(center: c + Offset(-size * 0.2, -size * 0.15), width: eye, height: eye),
        Paint()..color = WickColors.danger);
    canvas.drawRect(Rect.fromCenter(center: c + Offset(size * 0.2, -size * 0.15), width: eye, height: eye),
        Paint()..color = WickColors.danger);
    if (e.isTelegraphing) {
      // 돌진 전 신호: 붉은 테두리가 깜빡이고 머리 위에 !
      if ((t * 8).floor().isEven) {
        canvas.drawRect(rect.inflate(1.5), Paint()
          ..color = WickColors.danger
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
      }
      _text(canvas, '!', c - Offset(0, size / 2 + 7), 8, WickColors.danger, center: true);
    }
  }

  static void _player(Canvas canvas, FloorRun run, double t) {
    final p = run.player;
    final c = _o(p.pos);
    if (p.swingTimer > 0) {
      final w = p.weapon;
      final reach = w.reachTiles * tileSize;
      final sweep = w.arcDegrees * math.pi / 180;
      canvas.drawArc(Rect.fromCircle(center: c, radius: reach), p.swingAngle - sweep / 2, sweep, true,
          Paint()..color = WickColors.swing.withValues(alpha: (p.swingTimer / 0.15) * 0.55));
    }
    final blink = run.souls.isInvulnerable && !p.isSidestepping && (t * 16).floor().isEven;
    if (!blink) {
      canvas.drawRect(Rect.fromCenter(center: c, width: 11, height: 11), Paint()..color = WickColors.retriever);
      // 바라보는 쪽에 코(작은 점)
      final nose = c + Offset(p.facing.x * 5, p.facing.y * 5);
      canvas.drawRect(Rect.fromCenter(center: nose, width: 3, height: 3), Paint()..color = WickColors.retrieverDark);
      // 랜턴: 한손 무기는 손에, 양손 무기는 허리에 차요
      final lanternPos = p.weapon.isTwoHanded ? c + const Offset(0, 4) : c + Offset(-p.facing.y * 6, p.facing.x * 6);
      canvas.drawRect(Rect.fromCenter(center: lanternPos, width: 3, height: 4), Paint()..color = WickColors.lanternGlow);
    }
  }

  static void _darkness(Canvas canvas, FloorRun run, Vec cam, double t) {
    const screen = Rect.fromLTWH(0, 0, screenWidth, screenHeight);
    canvas.saveLayer(screen, Paint());
    canvas.drawRect(screen, Paint()..color = WickColors.darkness);
    void hole(Vec worldPos, double radius) {
      final center = Offset(worldPos.x + cam.x, worldPos.y + cam.y);
      final paint = Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = Gradient.radial(center, radius, const [
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ], const [0, 0.62, 1]);
      canvas.drawCircle(center, radius, paint);
    }

    var r = run.visionRadiusPx + 6;
    if (run.lantern.flickering) r *= 1 + math.sin(t * 23) * 0.05 + math.sin(t * 7) * 0.04;
    hole(run.player.pos, r);
    final a = run.altarPos;
    if (a != null) hole(a, 1.5 * tileSize + 6);
    canvas.restore();
    // 등불 빛을 살짝 주황으로
    final pc = Offset(run.player.pos.x + cam.x, run.player.pos.y + cam.y);
    canvas.drawCircle(pc, r, Paint()
      ..blendMode = BlendMode.plus
      ..shader = Gradient.radial(pc, r, const [Color(0x22FF9A3A), Color(0x00000000)]));
  }

  static void _hud(Canvas canvas, FloorRun run) {
    // 영혼 칸
    for (var i = 0; i < run.souls.max; i++) {
      final filled = i < run.souls.current;
      canvas.drawRect(Rect.fromLTWH(6 + i * 8.0, 5, 6, 6),
          Paint()..color = filled ? WickColors.soul : WickColors.soulEmpty);
    }
    // 기름 막대
    canvas.drawRect(const Rect.fromLTWH(6, 14, 50, 4), Paint()..color = const Color(0xFF2A1A10));
    canvas.drawRect(Rect.fromLTWH(6, 14, 50 * run.lantern.oil / Tuning.oilMax, 4),
        Paint()..color = WickColors.oil);
    _text(canvas, run.lantern.oil.ceil().toString(), const Offset(59, 12.5), 6, WickColors.oil);
    // 공포 스택
    for (var i = 0; i < run.lantern.fearStacks; i++) {
      canvas.drawRect(Rect.fromLTWH(6 + i * 5.0, 21, 3, 3), Paint()..color = WickColors.danger);
    }
    // 재
    canvas.drawRect(const Rect.fromLTWH(78, 5, 5, 5), Paint()..color = WickColors.ash);
    _text(canvas, '${run.ashCarried}', const Offset(86, 3.5), 6, WickColors.ash);
    // 무기 이름
    _text(canvas, run.player.weapon.koreanName, const Offset(78, 12.5), 6, WickColors.text);

    final boss = run.boss;
    if (boss != null) {
      const w = 120.0;
      const left = (screenWidth - w) / 2;
      _text(canvas, boss.kind.koreanName, const Offset(screenWidth / 2, 158), 6, WickColors.text, center: true);
      canvas.drawRect(const Rect.fromLTWH(left, 167, w, 4), Paint()..color = const Color(0xFF3A1214));
      canvas.drawRect(Rect.fromLTWH(left, 167, w * (boss.hp / boss.kind.hp).clamp(0, 1), 4),
          Paint()..color = WickColors.danger);
    }
  }

  static void _text(Canvas canvas, String s, Offset at, double size, Color color,
      {bool center = false, double alpha = 1}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: 'Roboto', fontSize: size, color: color.withValues(alpha: alpha), height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center ? at - Offset(tp.width / 2, tp.height / 2) : at);
  }
}
