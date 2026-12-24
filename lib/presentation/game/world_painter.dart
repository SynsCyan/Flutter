// presentation 계층: 게임 화면 그리기 (제미나이 도트 그림 + 예전 색 블록)
//
// FloorRun의 상태를 읽어서 320×180 화면에 그려요.
// 순서: 바깥 벽 → 방 타일 → 바닥 물건 → 적 → 리트리버 → 어둠(등불 구멍) → 보스 체력
// 그림(assets/sprites)을 아직 못 읽었으면 예전 색 블록으로 그려요(테스트도 이 길로 가요).
// 영혼·기름·무기·유물 같은 정보는 이제 화면 양옆 판(hud_panels.dart)에 있어요.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle, TextDirection;

import '../../application/game/floor_run.dart';
import '../../domain/game/enemy.dart';
import '../../domain/game/geometry.dart';
import '../../domain/game/floor_map.dart';
import '../../domain/game/room_layout.dart';
import '../../domain/game/room_decor.dart';
import '../../domain/game/special_rooms.dart';
import '../../domain/game/tuning.dart';
import '../../domain/game/weapon.dart';
import '../../infrastructure/game/wick_sprites.dart';
import 'hero_layers.dart';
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
    // 테두리는 방 위아래로 16픽셀씩 똑같이 나와서(12/20 아래 벽을 위와 같게) 가운데에 두면 돼요.
    return Vec(
      axis(l.pixelWidth, screenWidth, run.player.pos.x),
      axis(l.pixelHeight, screenHeight, run.player.pos.y),
    );
  }

  static void paint(Canvas canvas, FloorRun run) {
    final t = run.elapsed;
    canvas.drawRect(const Rect.fromLTWH(0, 0, screenWidth, screenHeight), Paint()..color = WickColors.night);
    final cam = cameraOffset(run);
    _outerWall(canvas, cam);
    canvas.save();
    canvas.translate(cam.x.roundToDouble(), cam.y.roundToDouble());
    _tiles(canvas, run);
    _decor(canvas, run, flat: true);
    _pedestal(canvas, run);
    _decor(canvas, run);
    _specialObjects(canvas, run, t);
    _altarAndStairs(canvas, run, t);
    for (final w in run.puddles) {
      if (!run.isVisible(w.pos)) continue;
      // 촛농 거인이 내려쳐 생긴 큰 웅덩이(12/24): 막 생김 → 퍼짐 → 가득 → 굳어서 흐려짐.
      if (w.big) {
        final k = 1 - w.ttl / w.maxTtl;
        final f = k < 0.08 ? 0 : (k < 0.18 ? 1 : (k < 0.75 ? 2 : 3));
        if (_spr(canvas, 'giantpuddle_$f', _o(w.pos))) continue;
      }
      // 잼민이 촛농 웅덩이 2종(12/20). 자리마다 하나를 골라요.
      if (_spr(canvas, 'wax_${_hash(w.pos.x.round(), w.pos.y.round()) % 2}', _o(w.pos))) continue;
      canvas.drawOval(Rect.fromCenter(center: _o(w.pos), width: 13, height: 9), Paint()..color = WickColors.wax);
    }
    for (final d in run.drops) {
      if (!run.isVisible(d.pos)) continue;
      final c = switch (d.kind) {
        DropKind.oil => WickColors.oil,
        DropKind.ash => WickColors.ash,
        DropKind.soulShard => WickColors.soul,
      };
      final bob = math.sin(t * 6 + d.pos.x) * 1;
      // 영혼은 체력 칸과 같은 불꽃 그림으로 보여 줘요(방 정리 보상이 눈에 띄게, 12/19).
      if (d.kind == DropKind.soulShard && _sprSized(canvas, 'flame_lit', _o(d.pos + Vec(0, bob)), 10)) continue;
      // 기름 방울·재 한 줌 그림(12/20)
      if (d.kind != DropKind.soulShard &&
          _spr(canvas, d.kind == DropKind.oil ? 'drop_oil' : 'drop_ash', _o(d.pos + Vec(0, bob)))) {
        continue;
      }
      canvas.drawRect(Rect.fromCenter(center: _o(d.pos + Vec(0, bob)), width: 5, height: 5), Paint()..color = c);
    }
    for (final e in run.enemies) {
      if (!run.isVisible(e.pos, margin: e.radius)) continue; // 빛 밖의 적은 안 보여요
      _enemy(canvas, run, e, t);
    }
    _player(canvas, run, t);
    // 플레이어보다 아래(앞)에 있는 물건은 플레이어 뒤에 한 번 더 그려서, 위에 올라선 것처럼 안 보이게 해요(12/20).
    _frontPass = true;
    _gravesInFront(canvas, run);
    _pedestal(canvas, run);
    _decor(canvas, run);
    _specialObjects(canvas, run, t);
    _altarAndStairs(canvas, run, t);
    _frontPass = false;
    for (final b in run.bones) {
      // 해골 파수꾼이 던진 뼈: 4장을 돌려 가며 빙글빙글(12/24)
      // 촛농 덩이(12/24 거인 버프): 2장을 번갈아, 날아가는 쪽으로 돌려 그려요.
      if (b.glob && _spr(canvas, 'glob_${(b.age * 8).floor() % 2}', _o(b.pos), rotation: b.velocity.angle)) continue;
      if (!_spr(canvas, 'bone_${(b.age * 14).floor() % 4}', _o(b.pos))) {
        canvas.drawRect(Rect.fromCenter(center: _o(b.pos), width: 4, height: 2), Paint()..color = WickColors.text);
      }
    }
    for (final p in run.projectiles) {
      // 활 화살(12/23): 위를 가리키는 화살 그림을 날아가는 쪽으로 돌려요.
      if (p.arrow && _spr(canvas, 'wpn_arrow', _o(p.pos), rotation: p.velocity.angle + math.pi / 2)) continue;
      // 날아가는 불꽃 3장을 돌려 가며 날아가는 쪽으로 돌려 그려요(12/20).
      final f = ((t * 14).floor() + p.pos.x.round()) % 3;
      if (_spr(canvas, 'fx_bolt_$f', _o(p.pos), rotation: p.velocity.angle)) continue;
      canvas.drawCircle(_o(p.pos), 2.5, Paint()..color = WickColors.flame);
      canvas.drawCircle(_o(p.pos), 1.2, Paint()..color = WickColors.text);
    }
    _effects(canvas, run);
    canvas.restore();

    if (run.room.type.isDark) _darkness(canvas, run, cam, t);
    if (run.room.type == RoomType.fog) _fog(canvas, t);

    canvas.save();
    canvas.translate(cam.x.roundToDouble(), cam.y.roundToDouble());
    for (final ft in run.texts) {
      // 긴 안내 글(예: 함정 방 안내)이 화면 밖으로 잘리지 않게 가로 위치를 화면 안으로 당겨요.
      final half = ft.text.length * 3.6 + 2;
      final x = ft.pos.x.clamp(-cam.x + half, -cam.x + screenWidth - half).toDouble();
      _text(canvas, ft.text, Offset(x, ft.pos.y), 7, WickColors.text,
          center: true, alpha: ft.ttl.clamp(0, 1).toDouble());
    }
    canvas.restore();
    _bossBar(canvas, run);
    _floorBanner(canvas, run);
  }

  static Offset _o(Vec v) => Offset(v.x, v.y);

  // ───────────── 도트 그림 돕기 ─────────────

  static final Paint _pix = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  static final Paint _white = Paint()
    ..filterQuality = FilterQuality.none
    ..colorFilter = const ColorFilter.mode(Color(0xFFFFFFFF), BlendMode.srcIn);

  static bool get _hasSprites => (WickSprites.current?.count ?? 0) > 0;

  /// 그림 [name]을 [at] 가운데(또는 [bottom]이면 발밑)에 그려요. 그림이 없으면 false.
  /// 그림을 높이 [height]픽셀로 줄여서 가운데에 그려요.
  static bool _sprSized(Canvas canvas, String name, Offset at, double height) {
    final img = WickSprites.current?[name];
    if (img == null) return false;
    final w = img.width * height / img.height;
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: at, width: w, height: height), _pix);
    return true;
  }

  /// [tile]이면 칸끼리 아주 조금(0.3픽셀) 겹쳐 그려요. 화면을 키울 때 칸 사이에
  /// 가는 틈이 보여서 벽이 끊겨 보이던 것을 막아요(첫 테스트 후기 12/19).
  static bool _spr(Canvas canvas, String name, Offset at,
      {bool bottom = false, double rotation = 0, bool flash = false, bool tile = false}) {
    final img = WickSprites.current?[name];
    if (img == null) return false;
    final w = img.width.toDouble(), h = img.height.toDouble();
    final src = Rect.fromLTWH(0, 0, w, h);
    final paint = flash ? _white : _pix;
    if (rotation == 0) {
      final top = bottom ? at.dy - h : at.dy - h / 2;
      final pad = tile ? 0.3 : 0.0;
      canvas.drawImageRect(
          img, src, Rect.fromLTWH((at.dx - w / 2).roundToDouble(), top.roundToDouble(), w + pad, h + pad), paint);
    } else {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(rotation);
      canvas.drawImageRect(img, src, Rect.fromLTWH(-w / 2, -h / 2, w, h), paint);
      canvas.restore();
    }
    return true;
  }

  /// 방(19×11칸)이 화면보다 조금 작아서 남는 가장자리를 어두운 벽돌로 채워요. 그래서 벽이 두꺼워 보여요.
  static void _outerWall(Canvas canvas, Vec cam) {
    if (!_hasSprites) return;
    for (var y = -1; y <= (screenHeight / tileSize).ceil(); y++) {
      for (var x = -1; x <= (screenWidth / tileSize).ceil(); x++) {
        _spr(canvas, 'wall_bricks', Offset(cam.x + (x + 0.5) * tileSize, cam.y + (y + 0.5) * tileSize), tile: true);
      }
    }
    canvas.drawRect(const Rect.fromLTWH(0, 0, screenWidth, screenHeight), Paint()..color = const Color(0xAA05070F));
  }

  static String _dirName(Vec v) {
    if (v.x.abs() > v.y.abs()) return v.x < 0 ? 'left' : 'right';
    return v.y < 0 ? 'up' : 'down';
  }

  static int _hash(int x, int y) => ((x * 73856093) ^ (y * 19349663)) & 0x7fffffff;

  static String _floorName(int x, int y, RoomType type) {
    final h = _hash(x, y) % 17;
    if (h == 0) return 'floor_cracked';
    if (h == 1) return 'floor_rubble';
    if (h == 2 && (type == RoomType.graveyard || type == RoomType.fog || type == RoomType.boss)) return 'floor_moss';
    return h % 4 == 0 ? 'floor_1' : 'floor_0';
  }

  /// 그림으로 방 타일을 그려요. 그림이 없으면 false를 돌려주고 색 블록으로 그려요.
  static bool _tileSprites(Canvas canvas, FloorRun run) {
    if (!_hasSprites) return false;
    final l = run.layout;
    for (var y = 0; y < l.height; y++) {
      for (var x = 0; x < l.width; x++) {
        final r = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
        final c = r.center;
        final tile = l.tileAt(x, y);
        if (tile == Tile.wall) continue; // 벽 칸은 테두리 그림(_frame)이 덮어요
        // 문 칸에는 바닥을 깔고, 문 그림은 테두리와 함께 그려요(_frame).
        _spr(canvas, _floorName(x, y, run.room.type), c, tile: true);
        switch (tile) {
          case Tile.grave:
            _spr(canvas, 'grave_${_hash(x, y) % 3}', Offset(c.dx, r.bottom), bottom: true);
          case Tile.spike:
            _spr(canvas, run.spikeUp(x) ? 'spike_up' : 'spike_down', c);
          case Tile.crumble:
            if (run.isPit(x, y)) {
              _spr(canvas, 'pit', c);
            } else if (run.isCracking(x, y)) {
              _spr(canvas, 'crumble_cracking', c + Offset(math.sin(run.elapsed * 60 + x), 0));
            } else {
              _spr(canvas, 'crumble', c);
            }
          default:
            break;
        }
      }
    }
    _frame(canvas, run);
    return true;
  }

  /// 이 그림을 [x],[y](왼쪽 위)에 그려요.
  static void _at(Canvas canvas, String name, double x, double y) {
    final img = WickSprites.current?[name];
    if (img == null) return;
    canvas.drawImage(img, Offset(x.roundToDouble(), y.roundToDouble()), _pix);
  }

  /// [name] 조각을 [from]부터 [to]까지 가로(또는 세로)로 이어 붙여요. 넘치는 부분은 잘라요.
  /// [name] 그림을 [area] 안에 이어 깔아요. [origin]은 그림 한 장이 놓이는 기준점이에요(이음매 위치를 맞춰요).
  static void _fill(Canvas canvas, String name, Rect area, Offset origin, {Path? clip}) {
    final img = WickSprites.current?[name];
    if (img == null) return;
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    canvas.save();
    canvas.clipRect(area);
    if (clip != null) canvas.clipPath(clip);
    final x0 = origin.dx - ((origin.dx - area.left) / iw).ceil() * iw;
    final y0 = origin.dy - ((origin.dy - area.top) / ih).ceil() * ih;
    for (var y = y0; y < area.bottom; y += ih) {
      for (var x = x0; x < area.right; x += iw) {
        _at(canvas, name, x, y);
      }
    }
    canvas.restore();
  }

  /// 방 둘레 테두리(잼민이 통합 목업을 자른 띠 그림, tool/art/slice_frame.py)를 그려요.
  /// 위·아래 32픽셀(테두리 돌 8 + 벽돌 면 24), 옆 27픽셀(큰 돌 10 + 잔돌 띠 17)이에요.
  /// 다섯째 후기(12/20): 구석이 안 이어져서 모서리 그림을 없애고, 띠를 끝까지 이은 뒤
  /// 벽돌 면끼리 구석에서 45도로 맞물리게 잘라요. 아래 벽도 위와 같은 두께로 늘리고 장식을 달았어요.
  /// 그 위에 문(닫힘·열림)과 장식을 얹어요. 어두운 방은 횃불을 걸지 않아요.
  static void _frame(Canvas canvas, FloorRun run) {
    final l = run.layout;
    final w = l.pixelWidth, h = l.pixelHeight;
    const t = tileSize;
    const rim = 8.0, side = 11.0; // 위 테두리 돌 높이, 옆 큰 돌이 바닥 둘레보다 바깥으로 나온 폭
    // 1) 옆벽 잔돌 띠(위·아래 테두리 돌 사이 전체)
    _fill(canvas, 'frame_left_inner', Rect.fromLTRB(-1, -16 + rim, t, h + 16 - rim), Offset(-1, h / 2));
    _fill(canvas, 'frame_right_inner', Rect.fromLTRB(w - t, -16 + rim, w + 1, h + 16 - rim), Offset(w - t, h / 2));
    // 2) 위·아래 벽돌 면: 구석은 사다리꼴로 잘라 옆 띠와 45도로 맞물려요.
    final topClip = Path()
      ..moveTo(-1, -16 + rim)
      ..lineTo(w + 1, -16 + rim)
      ..lineTo(w - t, t)
      ..lineTo(t, t)
      ..close();
    final bottomClip = Path()
      ..moveTo(t, h - t)
      ..lineTo(w - t, h - t)
      ..lineTo(w + 1, h + 16 - rim)
      ..lineTo(-1, h + 16 - rim)
      ..close();
    _fill(canvas, 'frame_top_face', Rect.fromLTRB(-1, -16 + rim, w + 1, t), Offset(w / 2, -16 + rim), clip: topClip);
    _fill(canvas, 'frame_bottom_face', Rect.fromLTRB(-1, h - t, w + 1, h + 16 - rim), Offset(w / 2, h - t),
        clip: bottomClip);
    // 구석 맞물린 줄을 진하게 그어요.
    final seam = Paint()
      ..color = const Color(0xCC0D0F1D)
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(-0.5, -16 + rim), const Offset(t, t), seam);
    canvas.drawLine(Offset(w + 0.5, -16 + rim), Offset(w - t, t), seam);
    canvas.drawLine(Offset(t, h - t), Offset(-0.5, h + 16 - rim), seam);
    canvas.drawLine(Offset(w - t, h - t), Offset(w + 0.5, h + 16 - rim), seam);
    // 3) 바깥 테두리 돌: 위·아래 줄은 끝에서 끝까지, 옆 큰 돌은 그 사이에.
    _fill(canvas, 'frame_left_outer', Rect.fromLTRB(-side, -16 + rim, -1, h + 16 - rim), Offset(-side, h / 2));
    _fill(canvas, 'frame_right_outer', Rect.fromLTRB(w + 1, -16 + rim, w + side, h + 16 - rim), Offset(w + 1, h / 2));
    _fill(canvas, 'frame_top_rim', Rect.fromLTRB(-side, -16, w + side, -16 + rim), Offset(w / 2, -16));
    _fill(
        canvas, 'frame_bottom_rim', Rect.fromLTRB(-side, h + 16 - rim, w + side, h + 16), Offset(w / 2, h + 16 - rim));
    // 4) 네 바깥 모서리: 위·아래 줄과 옆 큰 돌이 만나는 곳이 깨져 보여서(12/21 시안님 사진)
    //    13x13 정사각형 돌로 덮어요.
    for (final c in [Offset(-12, -17), Offset(w - 1, -17), Offset(-12, h + 4), Offset(w - 1, h + 4)]) {
      _at(canvas, 'frame_corner', c.dx, c.dy);
    }

    // 위·아래 벽 장식: 문 근처를 빼고 두 칸 간격 자리에 골라 걸어요.
    final dark = run.room.type.isDark;
    final up = l.doorTiles[Dir.up];
    final down = l.doorTiles[Dir.down];
    final doorX = up == null ? null : (up.x + 0.5) * t;
    final downX = down == null ? null : (down.x + 0.5) * t;
    void deco(String name, double cx, double topY) {
      final img = WickSprites.current?[name];
      if (img != null) _at(canvas, name, cx - img.width / 2, topY);
    }

    if (doorX != null && !dark) {
      deco('wall_torch', doorX - 22, -6);
      deco('wall_torch', doorX + 22, -6);
    }
    for (var cx = 2.5 * t; cx < w - 2.5 * t; cx += 2 * t) {
      if (doorX != null && (cx - doorX).abs() < 3 * t) continue;
      // 보스방 계단 문 자리 근처도 비워요(문은 특성을 고른 뒤에 생겨요).
      if (run.room.type == RoomType.boss && (cx - (l.stairsDoorTile.x + 0.5) * t).abs() < 2 * t) continue;
      switch (_hash(cx.toInt(), l.width) % 7) {
        case 0 when !dark:
          deco('wall_torch', cx, -6);
        case 1:
          deco('wall_banner', cx, -5);
        case 2:
          deco('wall_chain', cx, -7);
        case 3:
          deco(dark ? 'wall_skull_niche' : 'wall_candle_niche', cx, -5);
        default:
          break;
      }
    }
    // 아래 벽: 위와 겹치지 않게 다른 자리(한 칸 어긋나게)에 낮은 장식만 달아요.
    for (var cx = 3.5 * t; cx < w - 3.5 * t; cx += 2 * t) {
      if (downX != null && (cx - downX).abs() < 2.5 * t) continue;
      switch (_hash(cx.toInt() + 7, l.height) % 6) {
        case 0:
          deco(dark ? 'wall_skull_niche' : 'wall_candle_niche', cx, h - t + 3);
        case 1:
          deco('wall_banner', cx, h - t + 4);
        case 2:
          deco('wall_chain', cx, h - t + 2);
        case 3 when !dark:
          deco('wall_torch', cx, h - t + 2);
        default:
          break;
      }
    }

    // 구석 거미줄(왼쪽 위는 늘, 나머지는 방마다 골라요)
    _at(canvas, 'wall_cobweb', -1, -8);
    if (_hash(l.width, l.height + 1) % 2 == 0) _at(canvas, 'wall_cobweb_r', w - 21, -8);
    if (_hash(l.width + 3, l.height) % 2 == 0) _at(canvas, 'wall_cobweb_bl', -1, h + 8 - 22);

    final st = run.doorsOpen ? 'open' : 'closed';
    for (final e in l.doorTiles.entries) {
      final cx = (e.value.x + 0.5) * t, cy = (e.value.y + 0.5) * t;
      switch (e.key) {
        case Dir.up:
          deco('door_up_$st', cx, t - 28);
        case Dir.down:
          deco('door_down_$st', cx, h - t);
        case Dir.left:
          // 옆문(12/22 시안님): 위 문을 돌린 그림이라 벽을 따라 26픽셀, 벽 바깥 끝까지 28픽셀이에요.
          // 안쪽 벽 끝에 맞춰 바깥쪽으로 그려요.
          final img = WickSprites.current?['door_left_$st'];
          _at(canvas, 'door_left_$st', t - (img?.width ?? 28), cy - (img?.height ?? 26) / 2);
        case Dir.right:
          final img = WickSprites.current?['door_right_$st'];
          _at(canvas, 'door_right_$st', w - t, cy - (img?.height ?? 26) / 2);
      }
    }
    _stairsDoor(canvas, run, run.elapsed);
  }

  static void _tiles(Canvas canvas, FloorRun run) {
    if (_tileSprites(canvas, run)) return;
    final l = run.layout;
    final lit = !run.room.type.isDark;
    for (var y = 0; y < l.height; y++) {
      for (var x = 0; x < l.width; x++) {
        final r = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
        switch (l.tileAt(x, y)) {
          case Tile.floor:
          case Tile.pedestal:
            canvas.drawRect(r,
                Paint()..color = lit ? WickColors.floorLit : ((x + y).isEven ? WickColors.floorA : WickColors.floorB));
          case Tile.wall:
            canvas.drawRect(r, Paint()..color = WickColors.wall);
            canvas.drawRect(Rect.fromLTWH(r.left, r.top, tileSize, 4), Paint()..color = WickColors.wallTop);
          case Tile.grave:
            canvas.drawRect(r, Paint()..color = (x + y).isEven ? WickColors.floorA : WickColors.floorB);
            canvas.drawRRect(
                RRect.fromRectAndCorners(Rect.fromLTWH(r.left + 3, r.top + 2, 10, 13),
                    topLeft: const Radius.circular(5), topRight: const Radius.circular(5)),
                Paint()..color = WickColors.grave);
            canvas.drawRect(Rect.fromLTWH(r.left + 3, r.top + 12, 10, 3), Paint()..color = WickColors.graveDark);
          case Tile.chest:
          case Tile.spring:
          case Tile.owl:
            canvas.drawRect(r, Paint()..color = lit ? WickColors.floorLit : WickColors.floorA);
          case Tile.spike:
            canvas.drawRect(r, Paint()..color = (x + y).isEven ? WickColors.floorA : WickColors.floorB);
            final up = run.spikeUp(x);
            for (var i = 0; i < 3; i++) {
              final cx = r.left + 3 + i * 5.0;
              if (up) {
                final path = Path()
                  ..moveTo(cx - 2, r.bottom - 3)
                  ..lineTo(cx, r.top + 3)
                  ..lineTo(cx + 2, r.bottom - 3)
                  ..close();
                canvas.drawPath(path, Paint()..color = WickColors.spike);
              } else {
                canvas.drawRect(Rect.fromLTWH(cx - 1, r.top + 7, 2, 2), Paint()..color = WickColors.spikeDown);
              }
            }
          case Tile.crumble:
            if (run.isPit(x, y)) {
              canvas.drawRect(r, Paint()..color = WickColors.pit);
              break;
            }
            final shaking = run.isCracking(x, y);
            final dx = shaking ? math.sin(run.elapsed * 60 + x) * 1 : 0.0;
            canvas.drawRect(
                r.shift(Offset(dx, 0)), Paint()..color = shaking ? const Color(0xFF3A3040) : const Color(0xFF2E3550));
            final crack = Paint()
              ..color = WickColors.crack
              ..strokeWidth = 1;
            canvas.drawLine(Offset(r.left + 3 + dx, r.top + 4), Offset(r.left + 8 + dx, r.top + 9), crack);
            canvas.drawLine(Offset(r.left + 8 + dx, r.top + 9), Offset(r.left + 6 + dx, r.bottom - 2), crack);
            canvas.drawLine(Offset(r.left + 8 + dx, r.top + 9), Offset(r.right - 3 + dx, r.top + 7), crack);
          case Tile.door:
            canvas.drawRect(r, Paint()..color = run.doorsOpen ? WickColors.doorOpen : WickColors.doorClosed);
            if (!run.doorsOpen) {
              canvas.drawRect(r.deflate(4), Paint()..color = const Color(0xFF5A3420));
            }
        }
      }
    }
  }

  /// 플레이어 바로 아래 줄의 묘비를 플레이어 위에 다시 그려요.
  /// 상점방·보물방 장식. [flat]이면 바닥에 깔리는 것만, 아니면 서 있는 것을 이번 차례(앞·뒤)에 맞춰 그려요.
  static void _decor(Canvas canvas, FloorRun run, {bool flat = false}) {
    for (final d in run.decor) {
      if (d.flat != flat) continue;
      if (!flat && !_inPass(run, d.bottom)) continue;
      if (!run.isVisible(Vec(d.x, d.bottom - 6), margin: 14)) continue;
      final name = d.sprite == RoomDecor.batSprite ? _batFrame(run) : d.sprite;
      _spr(canvas, name, Offset(d.x, d.bottom), bottom: true);
    }
  }

  /// 박쥐 화부(12/24): 보통은 화로 불이 일렁이고 가끔 눈을 깜빡여요. 가까이 가면 날개를 들고 말해요.
  /// 영혼을 바꾸면 영혼이 화로에 들어가 불이 청록으로 타오르고, 재가 생기고, 인사해요(1.6초).
  static String _batFrame(FloorRun run) {
    final t = run.elapsed;
    final ex = run.batExchangeAt;
    if (ex != null && t - ex < 1.6) return 'bat_ex_${((t - ex) / 0.4).floor().clamp(0, 3)}';
    if (run.nearbyInteractable == Interactable.bat) return (t * 1.5).floor().isEven ? 'bat_talk' : 'bat_nod';
    return (t % 3.2) > 3.0 ? 'bat_idle_1' : 'bat_idle_0';
  }

  /// 맞음 불꽃(3장)·처치 연기(3장). 연기는 끝으로 갈수록 옅어져요.
  static void _effects(Canvas canvas, FloorRun run) {
    for (final f in run.effects) {
      final n = (f.progress * 3).floor().clamp(0, 2);
      final name = switch (f.kind) {
        EffectKind.hit => 'fx_hit_$n',
        EffectKind.smoke => 'fx_smoke_$n',
        EffectKind.boneBreak => 'bonebreak_$n',
        EffectKind.globSplat => 'glob_${(n + 1).clamp(2, 3)}',
      };
      final img = WickSprites.current?[name];
      if (img == null) continue;
      final w = img.width.toDouble(), h = img.height.toDouble();
      final alpha = f.kind == EffectKind.smoke ? (1.2 - f.progress).clamp(0.0, 1.0) : 1.0;
      final at = _o(f.pos) - (f.kind == EffectKind.smoke ? const Offset(0, 4) : Offset.zero);
      canvas.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, w, h),
          Rect.fromCenter(center: at, width: w, height: h),
          Paint()
            ..filterQuality = FilterQuality.none
            ..color = Color.fromRGBO(255, 255, 255, alpha));
    }
  }

  static void _gravesInFront(Canvas canvas, FloorRun run) {
    if (!_hasSprites) return;
    final l = run.layout;
    final py = run.player.pos.y;
    final row = (py / tileSize).floor() + 1;
    for (var y = row - 1; y <= row; y++) {
      for (var x = 0; x < l.width; x++) {
        if (l.tileAt(x, y) != Tile.grave) continue;
        final r = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
        if (r.center.dy <= py || !run.isVisible(Vec(r.center.dx, r.center.dy), margin: 8)) continue;
        _spr(canvas, 'grave_${_hash(x, y) % 3}', Offset(r.center.dx, r.bottom), bottom: true);
      }
    }
  }

  /// 지금 물건을 플레이어 앞(true)에 그리는 차례인지
  static bool _frontPass = false;

  /// [baseY]에 놓인 물건을 이번 차례에 그릴지. 플레이어보다 아래에 있으면 앞 차례에 그려요.
  static bool _inPass(FloorRun run, double baseY) => (baseY > run.player.pos.y) == _frontPass;

  static void _pedestal(Canvas canvas, FloorRun run) {
    final p = run.pedestalPos;
    if (p == null || !_inPass(run, p.y)) return;
    final w = run.pedestalWeapon;
    if (!_spr(canvas, w != null ? 'pedestal_on' : 'pedestal_off', _o(p + const Vec(0, 8)), bottom: true)) {
      canvas.drawRect(
          Rect.fromCenter(center: _o(p + const Vec(0, 3)), width: 14, height: 8), Paint()..color = WickColors.pedestal);
    }
    if (w != null &&
        _spr(canvas, HeroLayers.iconFor(w) ?? (w.isTwoHanded ? 'weapon_two' : 'weapon_one'), _o(p - const Vec(0, 9)))) {
      _text(canvas, w.koreanName, _o(p + const Vec(0, 13)), 6, WickColors.text, center: true);
    } else if (w != null) {
      final len = w.isTwoHanded ? 14.0 : 9.0;
      canvas.drawRect(Rect.fromCenter(center: _o(p - Vec(0, len / 2 + 5)), width: 2, height: len),
          Paint()..color = const Color(0xFFD8DCE6));
      canvas.drawRect(Rect.fromCenter(center: _o(p - const Vec(0, 6)), width: 6, height: 2),
          Paint()..color = WickColors.retrieverDark);
      _text(canvas, w.koreanName, _o(p + const Vec(0, 13)), 6, WickColors.text, center: true);
    }
  }

  /// 보물 상자, 함정 방 끝의 기름 샘·보상 상자, 올빼미 상인.
  static void _specialObjects(Canvas canvas, FloorRun run, double t) {
    final l = run.layout;
    for (var y = 0; y < l.height; y++) {
      for (var x = 0; x < l.width; x++) {
        final tile = l.tileAt(x, y);
        if (tile != Tile.chest && tile != Tile.spring && tile != Tile.owl) continue;
        final c = RoomLayout.centerOf(x, y);
        if (!run.isVisible(c, margin: 8) || !_inPass(run, c.y)) continue;
        final used = run.room.lootTaken;
        switch (tile) {
          case Tile.chest when _spr(canvas, used ? 'chest_open' : 'chest', _o(c + const Vec(0, 7)), bottom: true):
            final name = run.room.type == RoomType.trap ? TrapLoot.rewardChest.koreanName : '보물 상자';
            _text(canvas, used ? '빈 상자' : name, _o(c - const Vec(0, 12)), 6, WickColors.text, center: true);
          case Tile.spring when _spr(canvas, used ? 'spring_dry' : 'spring', _o(c + const Vec(0, 1))):
            _text(canvas, used ? '마른 샘' : TrapLoot.oilSpring.koreanName, _o(c - const Vec(0, 11)), 6, WickColors.text,
                center: true);
          case Tile.owl
              when _spr(canvas, (t * 0.7 % 3) < 0.12 ? 'owl_blink' : 'owl_idle', _o(c + const Vec(0, 8)), bottom: true):
            _text(canvas, '올빼미 상인', _o(c - const Vec(0, 23)), 6, WickColors.text, center: true);
          case Tile.chest:
            final body = Rect.fromCenter(center: _o(c + const Vec(0, 2)), width: 13, height: 9);
            canvas.drawRect(body, Paint()..color = used ? WickColors.chestOpen : WickColors.chest);
            if (used) {
              canvas.drawRect(Rect.fromLTWH(body.left, body.top - 5, 13, 3), Paint()..color = WickColors.chest);
            } else {
              canvas.drawRect(Rect.fromLTWH(body.left, body.top + 3, 13, 2), Paint()..color = WickColors.chestBand);
              canvas.drawRect(
                  Rect.fromCenter(center: body.center, width: 3, height: 3), Paint()..color = WickColors.chestBand);
            }
            final name = run.room.type == RoomType.trap ? TrapLoot.rewardChest.koreanName : '보물 상자';
            _text(canvas, used ? '빈 상자' : name, _o(c - const Vec(0, 12)), 6, WickColors.text, center: true);
          case Tile.spring:
            canvas.drawOval(Rect.fromCenter(center: _o(c + const Vec(0, 2)), width: 15, height: 10),
                Paint()..color = WickColors.springStone);
            final wobble = math.sin(t * 5) * 0.6;
            canvas.drawOval(Rect.fromCenter(center: _o(c + Vec(0, 2 + wobble)), width: 10, height: 6),
                Paint()..color = used ? WickColors.pit : WickColors.oil);
            _text(canvas, used ? '마른 샘' : TrapLoot.oilSpring.koreanName, _o(c - const Vec(0, 11)), 6, WickColors.text,
                center: true);
          case Tile.owl:
            final body = Rect.fromCenter(center: _o(c), width: 12, height: 14);
            canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(5)), Paint()..color = WickColors.owl);
            final blink = (t * 0.7 % 3) < 0.12;
            for (final dx in const [-3.0, 3.0]) {
              canvas.drawRect(Rect.fromCenter(center: _o(c + Vec(dx, -2)), width: 4, height: blink ? 1 : 4),
                  Paint()..color = WickColors.owlEye);
            }
            canvas.drawRect(Rect.fromCenter(center: _o(c + const Vec(0, 1.5)), width: 2, height: 2),
                Paint()..color = WickColors.chestBand);
            _text(canvas, '올빼미 상인', _o(c - const Vec(0, 13)), 6, WickColors.text, center: true);
          default:
            break;
        }
      }
    }
  }

  /// 짙은 안개: 어둠 위에 보랏빛 안개를 천천히 흘려요.
  static void _fog(Canvas canvas, double t) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, screenWidth, screenHeight), Paint()..color = WickColors.fog);
    for (var i = 0; i < 5; i++) {
      final x = (t * 8 + i * 90) % (screenWidth + 120) - 60;
      final y = 30.0 + i * 30 + math.sin(t * 0.7 + i) * 6;
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 120, height: 26), Paint()..color = const Color(0x223A3450));
    }
  }

  static void _altarAndStairs(Canvas canvas, FloorRun run, double t) {
    final rawAltar = run.altarPos;
    final a = rawAltar != null && _inPass(run, rawAltar.y) ? rawAltar : null;
    final usedAltar = run.altar?.rewardTaken != null;
    if (a != null && _spr(canvas, usedAltar ? 'altar_off' : 'altar_on', _o(a + const Vec(0, 12)), bottom: true)) {
      // 그림으로 그렸어요.
    } else if (a != null) {
      canvas.drawRect(Rect.fromCenter(center: _o(a + const Vec(0, 4)), width: 24, height: 14),
          Paint()..color = WickColors.altarStone);
      final used = run.altar?.rewardTaken != null;
      final flick = 1 + math.sin(t * 9) * 0.15;
      canvas.drawOval(Rect.fromCenter(center: _o(a - const Vec(0, 7)), width: 7 * flick, height: 10 * flick),
          Paint()..color = used ? WickColors.ash : WickColors.flame);
    }
    // 계단은 이제 위쪽 벽의 계단 문으로 그려요(_walls, 12/21).
  }

  /// 보스방 위쪽 벽의 계단 문(12/21 시안님 결정, 잼민이 08번 그림).
  /// 특성을 고르기 전엔 닫힌 돌문, 고르면 0.9초 동안 갈라지며 빛이 새고, 그다음 계단이 보여요.
  static void _stairsDoor(Canvas canvas, FloorRun run, double t) {
    if (run.room.type != RoomType.boss) return;
    final tile = run.layout.stairsDoorTile;
    final cx = (tile.x + 0.5) * tileSize;
    final opened = run.stairsOpenedAt;
    final age = opened == null ? -1.0 : run.elapsed - opened;
    final name = !run.stairsOpen
        ? 'door_stairs_closed'
        : age < FloorRun.stairsOpenSeconds
            ? 'door_stairs_opening'
            : 'door_stairs';
    final img = WickSprites.current?[name];
    const bottom = tileSize + 2.0; // 문 아래 끝은 바닥 줄에 맞춰요(위 문과 같은 높이).
    final top = bottom - (img?.height ?? 30);
    if (run.stairsOpen) {
      final pulse = 0.75 + 0.25 * math.sin(t * 3.2);
      // 문 앞 바닥에 번지는 빛
      canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, tileSize + 6), width: 40, height: 18),
          Paint()
            ..color = WickColors.flame.withValues(alpha: 0.22 * pulse)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }
    if (img != null) {
      _at(canvas, name, cx - img.width / 2, top);
    } else {
      canvas.drawRect(Rect.fromLTWH(cx - 10, top + 6, 20, 24),
          Paint()..color = run.stairsOpen ? WickColors.night : WickColors.wallTop);
    }
    if (!run.stairsOpen || age < FloorRun.stairsOpenSeconds) return;
    // 문 안쪽에서 올라오는 불티
    for (var i = 0; i < 4; i++) {
      final k = (t * 0.6 + i / 4) % 1;
      final x = cx + math.sin(t * 2 + i * 1.7) * 4;
      final y = top + 24 - k * 16;
      canvas.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), 1, 1),
          Paint()..color = WickColors.lanternGlow.withValues(alpha: 1 - k));
    }
  }

  static void _enemy(Canvas canvas, FloorRun run, Enemy e, double t) {
    final c = _o(e.pos);
    final size = e.radius * 2 + 2;
    if (_enemySprite(canvas, run, e, t)) {
      if (e.isTelegraphing) _text(canvas, '!', c - Offset(0, size / 2 + 9), 8, WickColors.danger, center: true);
      return;
    }
    var color = switch (e.kind) {
      EnemyKind.sootRat => WickColors.rat,
      EnemyKind.waxBlob => WickColors.blob,
      EnemyKind.sootRatKing => WickColors.ratKing,
      EnemyKind.skeletonGuard => WickColors.text,
      EnemyKind.shadowMoth => WickColors.rat,
      EnemyKind.waxGiant => WickColors.blob,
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
        canvas.drawRect(
            rect.inflate(1.5),
            Paint()
              ..color = WickColors.danger
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1);
      }
      _text(canvas, '!', c - Offset(0, size / 2 + 7), 8, WickColors.danger, center: true);
    }
  }

  static bool _enemySprite(Canvas canvas, FloorRun run, Enemy e, double t) {
    if (!_hasSprites) return false;
    final frame = ((t * 6 + e.pos.x * 0.05).floor()).isEven ? 0 : 1;
    final d = _dirName(run.player.pos - e.pos);
    final name = switch (e.kind) {
      EnemyKind.sootRat => 'rat_${d}_$frame',
      EnemyKind.sootRatKing => 'ratking_${d}_$frame',
      EnemyKind.waxBlob => e.state == EnemyState.crouch ? 'blob_squash' : 'blob_$frame',
      EnemyKind.skeletonGuard => 'skel_${d}_${_skeletonPose(e, frame)}',
      EnemyKind.shadowMoth => e.hurtFlash > 0
          ? 'moth_hurt'
          : (e.state == EnemyState.drain
              ? 'moth_drain_${(t * 8).floor() % 4}'
              : 'moth_fly_${(t * 10 + e.pos.x * 0.1).floor() % 4}'),
      EnemyKind.waxGiant => 'giant_${d}_${_giantPose(e, frame)}',
    };
    // 나방은 바닥에서 조금 떠서 날아요(그림 가운데를 몸 위쪽에 맞춰요).
    if (e.kind == EnemyKind.shadowMoth) {
      return _spr(canvas, name, _o(e.pos) - const Offset(0, 5), flash: e.hurtFlash > 0 && !_hasSpr('moth_hurt'));
    }
    final feet = _o(e.pos) + Offset(0, e.radius + 1);
    final flash = e.hurtFlash > 0 || (e.isTelegraphing && (t * 8).floor().isEven);
    return _spr(canvas, name, feet, bottom: true, flash: flash);
  }

  static bool _hasSpr(String name) => WickSprites.current?[name] != null;

  static String _skeletonPose(Enemy e, int frame) {
    if (e.hurtFlash > 0) return 'hurt';
    return switch (e.state) {
      EnemyState.windup => 'windup',
      EnemyState.recover => 'throw',
      _ => e.retreating ? 'back' : 'walk$frame',
    };
  }

  static String _giantPose(Enemy e, int frame) {
    if (e.hurtFlash > 0) return 'hurt';
    return switch (e.state) {
      EnemyState.crouch => 'raise',
      EnemyState.recover when e.justSlammed => 'slam',
      // 돌진: 전용 그림이 오기 전까지 걷는 그림으로 움츠림(깜빡임)·달리기·벽에 부딪혀 멈춤을 보여 줘요.
      EnemyState.windup => 'walk1',
      EnemyState.charge => 'walk${(e.stateTimer * 12).floor() % 2}',
      EnemyState.dash => 'hurt',
      _ => 'walk$frame',
    };
  }

  static Vec? _lastPlayerPos;
  static double _walkClock = 0;

  static bool _playerSprite(Canvas canvas, FloorRun run, double t) {
    if (!_hasSprites) return false;
    final p = run.player;
    final last = _lastPlayerPos;
    final moving = last != null && last.distanceTo(p.pos) > 0.05;
    _lastPlayerPos = p.pos;
    if (moving) _walkClock += 1 / 60;
    final d = _dirName(p.facing);
    String name;
    final feet = _o(p.pos) + const Offset(0, Player.radius + 2);
    // 12/22: 맨손 루멘 + 무기 겹쳐 그리기. 새 그림이 있으면 이쪽으로 그려요.
    if (HeroLayers.draw(canvas, run, feet, d, moving && (_walkClock * 6).floor().isOdd, t)) {
      if (p.isPickingUp) {
        _pickupItem(canvas, p.pickupShow, feet - const Offset(0, 24), t, run.lastRelic?.name, p.weapon);
      }
      return true;
    }
    if (p.isPickingUp) {
      // 아이템을 머리 위로 들어요(첫 테스트 후기 12/19).
      if (!_spr(canvas, 'hero_pickup', feet, bottom: true)) return false;
      _pickupItem(canvas, p.pickupShow, feet - const Offset(0, 22), t, run.lastRelic?.name, p.weapon);
      return true;
    }
    if (p.isSidestepping) {
      name = p.sidestepDir.x < 0 ? 'hero_dash_left' : 'hero_dash_right';
    } else {
      // 양손검을 들면 잼민이 양손검 루멘 그림으로 바꿔요(12/20). 그림이 없으면 예전 그림.
      final two = p.weapon.isTwoHanded && WickSprites.current?['hero2h_${d}_0'] != null;
      final pre = two ? 'hero2h' : 'hero';
      if (p.swingTimer > 0) {
        name = '${pre}_attack_$d';
      } else if (moving && (_walkClock * 6).floor().isOdd) {
        name = '${pre}_${d}_1'; // 옆으로 걸을 때도 둘째 칸이 있어요(12/19)
      } else {
        name = '${pre}_${d}_0';
      }
    }
    return _spr(canvas, name, feet, bottom: true);
  }

  /// 머리 위로 든 물건. 반짝이는 빛 위에 물건 모양을 작게 그려요.
  static void _pickupItem(Canvas canvas, PickupShow? what, Offset at, double t, [String? relic, Weapon? weapon]) {
    final glow = 0.35 + 0.15 * math.sin(t * 10);
    canvas.drawCircle(at, 7, Paint()..color = WickColors.lanternGlow.withValues(alpha: glow));
    switch (what) {
      case PickupShow.soul:
        if (_sprSized(canvas, 'flame_lit', at, 10)) return;
      case PickupShow.relic:
        // 잼민이 유물 아이콘(12/20)이 있으면 그 그림을 들어요.
        if (relic != null && _sprSized(canvas, 'relic_$relic', at, 12)) return;
        final path = Path()
          ..moveTo(at.dx, at.dy - 4)
          ..lineTo(at.dx + 4, at.dy)
          ..lineTo(at.dx, at.dy + 4)
          ..lineTo(at.dx - 4, at.dy)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFFF2C14E));
        canvas.drawPath(
            path,
            Paint()
              ..color = const Color(0xFF7A4E12)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1);
        return;
      case PickupShow.weapon:
        final icon = weapon == null ? null : HeroLayers.iconFor(weapon);
        if (icon != null && _spr(canvas, icon, at)) return;
        if (_spr(canvas, (weapon?.isTwoHanded ?? false) ? 'weapon_two' : 'weapon_one', at)) return;
        canvas.drawRect(Rect.fromCenter(center: at, width: 2, height: 9), Paint()..color = const Color(0xFFD8DCE6));
        canvas.drawRect(Rect.fromCenter(center: at + const Offset(0, 3), width: 6, height: 2),
            Paint()..color = const Color(0xFF8A5A2B));
        return;
      case PickupShow.oil:
        if (_spr(canvas, 'drop_oil', at)) return;
      case PickupShow.ash:
        if (_spr(canvas, 'drop_ash', at)) return;
      default:
        break;
    }
    final color = switch (what) {
      PickupShow.oil => WickColors.oil,
      PickupShow.ash => WickColors.ash,
      _ => WickColors.soul,
    };
    canvas.drawRect(Rect.fromCenter(center: at, width: 6, height: 6), Paint()..color = color);
  }

  static void _player(Canvas canvas, FloorRun run, double t) {
    final p = run.player;
    final c = _o(p.pos);
    // 활·스태프는 쏘는 무기라 베기 궤적을 그리지 않아요(12/23 시안님 "칼 휘두르는 모션이 나오네").
    if (p.swingTimer > 0 && p.weapon.arcDegrees > 0) {
      final w = p.weapon;
      final reach = w.reachTiles * tileSize;
      final sweep = w.arcDegrees * math.pi / 180;
      if (_slash(canvas, c, reach, p.swingAngle, p.swingTimer / 0.15, w.isTwoHanded)) {
        // 잼민이 베기 궤적 그림을 썼어요.
      } else {
        canvas.drawArc(Rect.fromCircle(center: c, radius: reach), p.swingAngle - sweep / 2, sweep, true,
            Paint()..color = WickColors.swing.withValues(alpha: (p.swingTimer / 0.15) * 0.55));
      }
    }
    final blink = run.souls.isInvulnerable && !p.isSidestepping && !p.isPickingUp && (t * 16).floor().isEven;
    if (!blink && _playerSprite(canvas, run, t)) return;
    if (!blink) {
      canvas.drawRect(Rect.fromCenter(center: c, width: 11, height: 11), Paint()..color = WickColors.retriever);
      // 바라보는 쪽에 코(작은 점)
      final nose = c + Offset(p.facing.x * 5, p.facing.y * 5);
      canvas.drawRect(Rect.fromCenter(center: nose, width: 3, height: 3), Paint()..color = WickColors.retrieverDark);
      // 랜턴: 한손 무기는 손에, 양손 무기는 허리에 차요
      final lanternPos = p.weapon.isTwoHanded ? c + const Offset(0, 4) : c + Offset(-p.facing.y * 6, p.facing.x * 6);
      canvas.drawRect(
          Rect.fromCenter(center: lanternPos, width: 3, height: 4), Paint()..color = WickColors.lanternGlow);
    }
  }

  /// 베기 궤적(한손검 3장, 양손검 3장). 그림은 볼록한 쪽이 왼쪽이라, 휘두르는 쪽으로 돌려 그려요.
  /// [left]는 남은 시간 비율(1 → 0).
  static bool _slash(Canvas canvas, Offset c, double reach, double angle, double left, bool two) {
    final n = ((1 - left) * 3).floor().clamp(0, 2);
    final img = WickSprites.current?['fx_${two ? 'slash2' : 'slash1'}_$n'];
    if (img == null) return false;
    final w = img.width.toDouble(), h = img.height.toDouble();
    // 볼록한 끝이 닿는 거리(reach)에 오게, 높이는 지름만큼(넓게 휘두르는 양손검은 조금 더) 맞춰요.
    final dh = reach * (two ? 2.1 : 1.8);
    final dw = dh * w / h;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle - math.pi);
    canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, w, h),
        Rect.fromLTWH(-reach, -dh / 2, dw, dh),
        Paint()
          ..filterQuality = FilterQuality.none
          ..color = const Color(0xE6FFFFFF));
    canvas.restore();
    return true;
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
        ], const [
          0,
          0.62,
          1
        ]);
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
    canvas.drawCircle(
        pc,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = Gradient.radial(pc, r, const [Color(0x22FF9A3A), Color(0x00000000)]));
  }

  static Paint _alpha(double a) => Paint()
    ..filterQuality = FilterQuality.none
    ..color = Color.fromRGBO(255, 255, 255, a.clamp(0.0, 1.0));

  static void _img(Canvas canvas, Image img, Rect dst, [Paint? paint]) =>
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, paint ?? _pix);

  // 보스가 맞은 만큼 크림색 띠가 잠깐 남았다가 따라 줄어요(방금 잃은 체력).
  static Enemy? _lagBoss;
  static double _lagHp = 0, _lagAt = 0;

  /// 보스 체력 막대(화면 아래 가운데). 영혼·기름·무기·유물은 양옆 판으로 옮겼어요.
  /// 잼민이 막대 그림(12/24): 등불 달린 돌 틀, 빨간 채움, 크림색 "방금 잃은 체력" 띠, 이름판과 해골.
  static void _bossBar(Canvas canvas, FloorRun run) {
    final boss = run.boss;
    if (boss == null) {
      _lagBoss = null;
      return;
    }
    final ratio = (boss.hp / boss.kind.hp).clamp(0.0, 1.0).toDouble();
    final t = run.elapsed;
    if (!identical(_lagBoss, boss)) {
      _lagBoss = boss;
      _lagHp = boss.hp;
    } else if (_lagHp > boss.hp) {
      _lagHp -= (_lagHp - boss.hp) * ((t - _lagAt) * 3).clamp(0.0, 1.0);
    } else {
      _lagHp = boss.hp;
    }
    _lagAt = t;
    final lag = (_lagHp / boss.kind.hp).clamp(0.0, 1.0).toDouble();

    final sp = WickSprites.current;
    final frame = sp?['ui_boss_frame'], fill = sp?['ui_boss_fill'], lost = sp?['ui_boss_lost'];
    final plate = sp?['ui_boss_plate'], skull = sp?['ui_boss_skull'];
    if (frame == null || fill == null || lost == null || plate == null) {
      const w = 120.0;
      const left = (screenWidth - w) / 2;
      _text(canvas, boss.kind.koreanName, const Offset(screenWidth / 2, screenHeight - 22), 6, WickColors.text,
          center: true);
      canvas.drawRect(const Rect.fromLTWH(left, screenHeight - 13, w, 4), Paint()..color = const Color(0xFF3A1214));
      canvas.drawRect(Rect.fromLTWH(left, screenHeight - 13, w * ratio, 4), Paint()..color = WickColors.danger);
      return;
    }
    final fw = frame.width.toDouble(), fh = frame.height.toDouble();
    final left = ((screenWidth - fw) / 2).roundToDouble(), top = screenHeight - fh - 3;
    // 틀 안쪽 빈 곳(틀 그림 픽셀 기준): x 12~148, y 6~13
    const inX = 12.0, inY = 6.0, inW = 136.0, inH = 7.0;
    void strip(Image img, double r) {
      if (r <= 0) return;
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width * r, img.height.toDouble()),
          Rect.fromLTWH(left + inX, top + inY, inW * r, inH), _pix);
    }

    _img(canvas, frame, Rect.fromLTWH(left, top, fw, fh));
    strip(lost, lag);
    strip(fill, ratio);
    final pw = plate.width.toDouble(), ph = plate.height.toDouble();
    final pl = ((screenWidth - pw) / 2).roundToDouble(), pt = top - ph + 3;
    _img(canvas, plate, Rect.fromLTWH(pl, pt, pw, ph));
    if (skull != null) {
      _img(canvas, skull,
          Rect.fromLTWH(pl + 5, pt + (ph - skull.height) / 2, skull.width.toDouble(), skull.height.toDouble()));
    }
    _text(canvas, boss.kind.koreanName, Offset(screenWidth / 2 + 4, pt + ph / 2), 6.5, WickColors.text, center: true);
  }

  /// 층 안내 판: 1층을 시작할 때와 계단으로 내려갈 때 화면 위 가운데에 "N층"을 잠깐 보여요.
  /// 5층은 서리 낀 판이에요.
  static void _floorBanner(Canvas canvas, FloorRun run) {
    final at = run.floorBannerAt;
    if (at == null) return;
    final age = run.elapsed - at;
    if (age < 0 || age > FloorRun.floorBannerSeconds) return;
    final a = age < 0.25
        ? age / 0.25
        : (age > FloorRun.floorBannerSeconds - 0.5 ? (FloorRun.floorBannerSeconds - age) / 0.5 : 1.0);
    final drop = age < 0.25 ? (1 - age / 0.25) * -6 : 0.0;
    final img = WickSprites.current?[run.floor >= 5 ? 'ui_floor_banner_frost' : 'ui_floor_banner'];
    final cy = 30.0 + drop;
    if (img != null) {
      final w = img.width.toDouble(), h = img.height.toDouble();
      _img(canvas, img, Rect.fromLTWH(((screenWidth - w) / 2).roundToDouble(), (cy - h / 2).roundToDouble(), w, h),
          _alpha(a));
    }
    _text(canvas, '${run.floor}층', Offset(screenWidth / 2, cy), 11, const Color(0xFFFFF6D2), center: true, alpha: a);
  }

  static void _text(Canvas canvas, String s, Offset at, double size, Color color,
      {bool center = false, double alpha = 1}) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(fontFamily: 'Roboto', fontSize: size, color: color.withValues(alpha: alpha), height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center ? at - Offset(tp.width / 2, tp.height / 2) : at);
  }
}
