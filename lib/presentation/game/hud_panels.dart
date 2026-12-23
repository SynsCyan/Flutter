// presentation 계층: 게임 화면 양옆 판(HUD)
//
// 시안님 스케치(12/18) 그대로 화면을 세 칸으로 나눠요.
// - 왼쪽 판: 영혼 불꽃 체력 10칸(2줄), 기름 막대, 공포 점, 무기 칸, 재·기본 스텟 칸, 그 아래 조이스틱
// - 가운데: 384×216 게임 화면(방 하나 + 둘레 테두리)
// - 오른쪽 판: 일시정지, 미니맵, 유물·특성 목록 칸, 그 아래 특수키·랜턴·공격 버튼
// 재 개수와 기본 스텟은 12/20 시안님 요청으로 왼쪽 무기 칸 아래로 옮겼어요.
// 마지막 남은 불꽃 한 칸에는 쉴드가 걸린 듯한 고리를 그려요(규칙은 그대로, 보이는 것만).
// 버튼과 조이스틱 자리는 [HudLayout] 한 곳에서 정해서 touch_controls.dart도 같이 써요.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/game/floor_run.dart';
import '../../domain/game/floor_map.dart';
import '../../infrastructure/game/wick_sprites.dart';
import 'hero_layers.dart';
import 'mini_map.dart';
import 'palette.dart';

/// 화면 크기에서 양옆 판, 게임 화면, 버튼 자리를 계산해요.
class HudLayout {
  final Size screen;
  late final double panel; // 양옆 판 한 쪽 너비
  late final Rect game; // 320×180 게임 화면 자리(16:9)
  late final double big; // 공격 버튼 지름
  late final double small; // 나머지 버튼 지름
  late final double gap;
  late final double stickRadius;

  /// 판 하나는 적어도 화면 너비의 12%예요(제미나이 프레임 2안 기준).
  static const double minPanelShare = 0.12;

  HudLayout(this.screen) {
    final w = screen.width, h = screen.height;
    var p = math.max((w - h * 16 / 9) / 2, w * minPanelShare);
    var gw = w - 2 * p;
    var gh = gw * 9 / 16;
    if (gh > h) {
      gh = h;
      gw = gh * 16 / 9;
      p = (w - gw) / 2;
    }
    panel = p;
    game = Rect.fromLTWH(p, (h - gh) / 2, gw, gh);
    gap = math.max(4, p * 0.06);
    big = math.min(p * 0.74, h * 0.19);
    small = math.min((p - gap * 3) / 2, big * 0.68);
    stickRadius = math.min(p * 0.42, h * 0.12);
  }

  Rect get left => Rect.fromLTWH(0, 0, panel, screen.height);
  Rect get right => Rect.fromLTWH(screen.width - panel, 0, panel, screen.height);

  // 오른쪽 판 버튼(기획서 12/18): 위 줄 [특수키][랜턴], 아래 [공격(큰 버튼)]
  // 랜턴 버튼은 짧게 누르면 불꽃 던지기, 1초 길게 누르면 영혼으로 기름 채우기예요.
  Offset get attackCenter => Offset(right.center.dx, screen.height - gap * 2 - big / 2);
  Offset get specialCenter =>
      Offset(right.center.dx - small / 2 - gap / 2, attackCenter.dy - big / 2 - gap * 1.5 - small / 2);
  Offset get lanternCenter => Offset(right.center.dx + small / 2 + gap / 2, specialCenter.dy);
  double get pauseSize => math.min(28, panel * 0.32);

  /// 오른쪽 판에서 미니맵·스텟 칸이 쓸 수 있는 아래 끝.
  double get rightInfoBottom => specialCenter.dy - small / 2 - gap * 1.5;

  // 왼쪽 판 아래 조이스틱 받침
  Offset get stickCenter => Offset(panel / 2, screen.height - gap * 2 - stickRadius);
  double get leftInfoBottom => stickCenter.dy - stickRadius - gap * 1.5;
}

/// 판 바탕: 잼민이 HUD 프레임(12/20)의 돌 테두리 판(모서리 판, 테두리, 바탕)을 9칸으로 늘려 그려요.
/// 그림(가로 182)을 판 너비에 맞게 줄여서, 모서리 판은 비율 그대로 두고 가운데만 늘려요.
class HudPanelBackground extends StatelessWidget {
  final HudLayout layout;
  const HudPanelBackground({super.key, required this.layout});

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PanelBgPainter(layout));
}

class _PanelBgPainter extends CustomPainter {
  final HudLayout l;
  _PanelBgPainter(this.l);

  static const _center = Rect.fromLTRB(32, 20, 150, 22);

  @override
  void paint(Canvas canvas, Size size) {
    final img = WickSprites.current?['hud_panel'];
    for (final r in [l.left, l.right]) {
      if (img != null) {
        final s = r.width / img.width;
        canvas.save();
        canvas.translate(r.left, r.top);
        canvas.scale(s);
        canvas.drawImageNine(img, _center, Rect.fromLTWH(0, 0, img.width.toDouble(), r.height / s),
            Paint()..filterQuality = FilterQuality.none);
        canvas.restore();
      } else {
        canvas.drawRect(r, Paint()..color = const Color(0xFF0D0F1C));
        canvas.drawRect(
            r.deflate(3),
            Paint()
              ..color = const Color(0xFF3A4058)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
    }
  }

  @override
  bool shouldRepaint(_PanelBgPainter old) => old.l.screen != l.screen;
}

/// 칸 테두리(무기·재·스텟·미니맵·유물 칸): HUD 프레임의 미니맵 칸 그림을 9칸으로 늘려요.
/// 12/21: 웹에서 이미지 장식(centerSlice+scale)이 큰 칸에서 테두리를 두껍게 늘려 그려서(시안님 사진),
/// 판 바탕처럼 캔버스를 줄인 뒤 drawImageNine으로 직접 그려요.
const Decoration hudBox = _HudBoxDecoration();

class _HudBoxDecoration extends Decoration {
  const _HudBoxDecoration();

  /// 그림 픽셀 2.2개가 화면 1칸이에요(테두리 두께 약 8).
  static const double scale = 2.2;
  static const Rect center = Rect.fromLTRB(18, 18, 137, 138);

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _HudBoxPainter();
}

class _HudBoxPainter extends BoxPainter {
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final rect = offset & size;
    canvas.drawRect(rect.deflate(2), Paint()..color = const Color(0xFF0B0B18));
    final img = WickSprites.current?['hud_box'];
    if (img == null) {
      canvas.drawRect(
          rect.deflate(1),
          Paint()
            ..color = const Color(0xFF6E7896)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      return;
    }
    const s = 1 / _HudBoxDecoration.scale;
    // 칸이 테두리 두 배보다 작으면 테두리도 같이 줄여요.
    final fit = math.min(1.0, math.min(size.width / (36 * s), size.height / (36 * s)));
    final k = s * fit;
    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.scale(k);
    canvas.drawImageNine(img, _HudBoxDecoration.center, Rect.fromLTWH(0, 0, size.width / k, size.height / k),
        Paint()..filterQuality = FilterQuality.none);
    canvas.restore();
  }
}

/// 왼쪽 판 위쪽: 영혼 불꽃, 기름, 공포, 무기.
class LeftHudPanel extends StatelessWidget {
  final FloorRun run;
  final ValueListenable<int> frame;
  final HudLayout layout;
  const LeftHudPanel({super.key, required this.run, required this.frame, required this.layout});

  @override
  Widget build(BuildContext context) {
    final l = layout;
    final width = l.panel - l.gap * 2;
    final avail = l.leftInfoBottom - l.gap * 2;
    // 재·스텟 칸 자리를 남기려고 불꽃 칸은 높이의 48%까지만 써요(12/20).
    final slot = math.min((width - l.gap) / 2, avail * 0.48 / (SoulSlots.slots / 2));
    return Padding(
      padding: EdgeInsets.all(l.gap),
      child: ValueListenableBuilder<int>(
        valueListenable: frame,
        builder: (_, __, ___) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            key: const Key('hud_souls'),
            height: slot * SoulSlots.slots / 2 + 2,
            child: CustomPaint(
                painter: SoulSlots(current: run.souls.current, max: run.souls.max, slot: slot, t: run.elapsed)),
          ),
          SizedBox(height: l.gap),
          SizedBox(
            key: const Key('hud_oil'),
            height: math.max(16, width * 0.34), // 놋쇠 틀 비율(158×65)에 가깝게
            child: CustomPaint(painter: _OilPainter(run.lantern.oil / run.lantern.maxOil, run.lantern.oil.ceil())),
          ),
          SizedBox(height: l.gap * 0.6),
          SizedBox(
            height: 6,
            child: CustomPaint(painter: _FearPainter(run.lantern.fearStacks)),
          ),
          SizedBox(height: l.gap),
          _WeaponSlot(
              name: run.player.weapon.koreanName,
              icon: HeroLayers.iconFor(run.player.weapon),
              twoHanded: run.player.weapon.isTwoHanded,
              height: math.min(slot * 1.1, 44)),
          SizedBox(height: l.gap),
          Expanded(child: _StatsBox(run: run, font: (width * 0.11).clamp(7.0, 11.0))),
        ]),
      ),
    );
  }
}

/// 영혼 불꽃 10칸(2열 5줄). 켜진 불꽃 = 남은 영혼, 꺼진 심지 = 잃은 칸, 흐린 칸 = 아직 없는 칸.
/// 마지막 남은 한 칸에는 쉴드 고리가 보여요.
class SoulSlots extends CustomPainter {
  static const int slots = 10;
  final int current;
  final int max;
  final double slot;
  final double t;
  SoulSlots({required this.current, required this.max, required this.slot, required this.t});

  /// 이번 판에서 쉴드 고리를 그릴 칸 번호(없으면 null). 시험에서도 써요.
  static int? shieldIndex(int current) => current == 1 ? 0 : null;

  @override
  void paint(Canvas canvas, Size size) {
    final sp = WickSprites.current;
    for (var i = 0; i < slots; i++) {
      final col = i % 2, row = i ~/ 2;
      final rect = Rect.fromLTWH(col * (slot + 2), row * slot, slot, slot);
      final lit = i < current;
      final owned = i < max;
      final shield = shieldIndex(current) == i;
      final name = shield
          ? 'flame_shield'
          : lit
              ? ((t * 4 + i).floor().isEven ? 'flame_lit' : 'flame_lit2')
              : 'flame_empty';
      final img = sp?[name];
      final paint = Paint()..filterQuality = FilterQuality.none;
      if (!owned) paint.color = const Color(0x33FFFFFF);
      if (img != null) {
        final grow = shield ? 1 + math.sin(t * 5) * 0.04 : 1.0;
        final dst = Rect.fromCenter(center: rect.center, width: slot * grow, height: slot * grow);
        canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, paint);
      } else {
        final c = rect.center;
        canvas.drawCircle(c, slot * 0.3,
            Paint()..color = lit ? WickColors.soul : WickColors.soulEmpty.withValues(alpha: owned ? 1 : 0.3));
        if (shield) {
          canvas.drawCircle(
              c,
              slot * 0.46,
              Paint()
                ..color = WickColors.soul
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2);
        }
      }
    }
  }

  @override
  bool shouldRepaint(SoulSlots old) => true;
}

/// 기름 막대: HUD 프레임의 놋쇠 틀(158×65) 안 홈(가로 11~149, 세로 25~45)에 기름 양만큼 주황을 채워요.
class _OilPainter extends CustomPainter {
  final double ratio;
  final int value;
  _OilPainter(this.ratio, this.value);

  static const _w = 158.0, _h = 65.0;
  static const _trough = Rect.fromLTRB(11, 25, 149, 46);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = WickSprites.current?['hud_oil_frame'];
    final sx = size.width / _w, sy = size.height / _h;
    final trough = Rect.fromLTRB(_trough.left * sx, _trough.top * sy, _trough.right * sx, _trough.bottom * sy);
    final full = Rect.fromLTWH(trough.left, trough.top, trough.width * ratio.clamp(0, 1), trough.height);
    if (frame != null) {
      canvas.drawImageRect(
          frame, Rect.fromLTWH(0, 0, _w, _h), Offset.zero & size, Paint()..filterQuality = FilterQuality.none);
      canvas.drawRect(full, Paint()..color = WickColors.oil);
      canvas.drawRect(
          Rect.fromLTWH(full.left, full.top, full.width, full.height * 0.3), Paint()..color = const Color(0x55FFFFFF));
    } else {
      final tube = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
      canvas.drawRRect(tube, Paint()..color = const Color(0xFF2A1A10));
      canvas.save();
      canvas.clipRRect(tube);
      canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width * ratio.clamp(0, 1), size.height), Paint()..color = WickColors.oil);
      canvas.restore();
    }
    final tp = TextPainter(
      text: TextSpan(
          text: '기름 $value',
          style: TextStyle(
              fontFamily: 'Roboto',
              color: WickColors.text,
              fontSize: trough.height * 0.8,
              height: 1,
              shadows: const [Shadow(color: Color(0xFF000000), blurRadius: 2)])),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(trough.center.dx - tp.width / 2, trough.center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_OilPainter old) => old.ratio != ratio || old.value != value;
}

class _FearPainter extends CustomPainter {
  final int stacks;
  _FearPainter(this.stacks);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < stacks; i++) {
      canvas.drawCircle(Offset(4 + i * 9.0, size.height / 2), 3, Paint()..color = WickColors.danger);
    }
  }

  @override
  bool shouldRepaint(_FearPainter old) => old.stacks != stacks;
}

class _WeaponSlot extends StatelessWidget {
  final String name;
  final bool twoHanded;
  final double height;

  /// 들고 있는 무기 그림(12/23: 활을 들어도 칼 그림이 나와서 바꿨어요). 없으면 한손·양손 아이콘
  final String? icon;
  const _WeaponSlot({required this.name, required this.twoHanded, required this.height, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('hud_weapon'),
      height: height,
      alignment: Alignment.center,
      decoration: hudBox,
      child: FittedBox(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          // 잼민이 무기 아이콘(12/20) + 이름
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SpriteBox(icon ?? (twoHanded ? 'weapon_two' : 'weapon_one'), size: 20),
            const SizedBox(width: 3),
            Text(name, style: const TextStyle(color: WickColors.text, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

/// 왼쪽 무기 칸 아래: 지금 가진 재와 기본 스텟(공격·공격 간격·이동·행운·빛).
class _StatsBox extends StatelessWidget {
  final FloorRun run;
  final double font;
  const _StatsBox({required this.run, required this.font});

  @override
  Widget build(BuildContext context) {
    String trim(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
    final move = run.stats.moveTilesPerSecond * run.boosts.moveScale;
    return Container(
      key: const Key('hud_stats'),
      padding: const EdgeInsets.all(7),
      decoration: hudBox,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          maxHeight: double.infinity,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(key: const Key('hud_ash'), children: [
              Text('재', style: TextStyle(color: WickColors.ash, fontSize: font * 1.1, height: 1.3)),
              const Spacer(),
              Text('${run.ashCarried}', style: TextStyle(color: WickColors.text, fontSize: font * 1.1, height: 1.3)),
            ]),
            SizedBox(height: font * 0.2),
            // 좁은 판이라 두 줄씩 나란히 보여 줘요.
            for (final pair in [
              [('공격', run.attackDamage.toStringAsFixed(1)), ('공속', run.attackInterval.toStringAsFixed(1))],
              [('이동', '${trim(move)}칸'), ('행운', '${run.stats.luck}')],
              [('빛', '${trim(run.lantern.visionTiles)}칸'), null],
            ])
              Row(children: [
                for (final c in pair)
                  Expanded(
                      child: c == null
                          ? const SizedBox()
                          : Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: RightHudPanel._stat(c.$1, c.$2, font * 0.85))),
              ]),
          ]),
        ),
      ),
    );
  }
}

/// 오른쪽 판 위쪽: 미니맵과 유물·특성 목록 칸.
class RightHudPanel extends StatelessWidget {
  final FloorRun run;
  final ValueListenable<int> frame;
  final HudLayout layout;
  const RightHudPanel({super.key, required this.run, required this.frame, required this.layout});

  @override
  Widget build(BuildContext context) {
    final l = layout;
    final width = l.panel - l.gap * 2;
    final cell = math.min((width - 20) / FloorMap.gridSize, (l.rightInfoBottom * 0.3) / FloorMap.gridSize);
    final font = (width * 0.11).clamp(7.0, 11.0);
    return Padding(
      padding: EdgeInsets.fromLTRB(l.gap, l.gap + l.pauseSize + l.gap * 0.5, l.gap, 0),
      child: ValueListenableBuilder<int>(
        valueListenable: frame,
        builder: (_, __, ___) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            decoration: hudBox,
            // 틀 두께(약 8px)보다 넉넉히 띄워서 방이 틀에 겹치지 않게 해요.
            padding: const EdgeInsets.all(10),
            alignment: Alignment.center,
            child: MiniMap(run: run, cell: cell),
          ),
          SizedBox(height: l.gap),
          SizedBox(
            height: math.max(0, l.rightInfoBottom - (l.gap * 2.5 + l.pauseSize + cell * FloorMap.gridSize + 20)),
            child: Container(
              key: const Key('hud_relics'),
              // 테두리 두께(약 8)보다 넉넉히 띄워서 글자가 테두리에 안 걸쳐요(12/21).
              padding: const EdgeInsets.fromLTRB(10, 10, 9, 9),
              decoration: hudBox,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  maxHeight: double.infinity,
                  child:
                      Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('유물', style: TextStyle(color: WickColors.mapTreasure, fontSize: font, height: 1.2)),
                    if (run.relics.isEmpty)
                      Text('없음', style: TextStyle(color: const Color(0xFF8A90A8), fontSize: font * 0.9, height: 1.2)),
                    // 유물 아이콘(잼민이 04번 시트, 12/20)과 이름
                    for (final r in run.relics)
                      Padding(
                        padding: EdgeInsets.only(top: font * 0.2),
                        child: Row(children: [
                          SpriteBox('relic_${r.name}', size: font * 1.8),
                          SizedBox(width: font * 0.3),
                          Expanded(
                            child: Text(r.koreanName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: WickColors.text, fontSize: font * 0.9, height: 1.2)),
                          ),
                        ]),
                      ),
                    // 보스 특성(12/19 시안님 결정): 데모는 1층에서 끝나서 효과는 2층부터예요. 고른 것만 보여 줘요.
                    if (run.traits.isNotEmpty) ...[
                      SizedBox(height: font * 0.4),
                      Text('특성',
                          key: const Key('hud_traits'),
                          style: TextStyle(color: WickColors.lanternGlow, fontSize: font, height: 1.2)),
                      for (final t in run.traits)
                        Text('· ${t.koreanName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: WickColors.text, fontSize: font * 0.9, height: 1.2)),
                      Text('2층부터 적용',
                          style: TextStyle(color: const Color(0xFF8A90A8), fontSize: font * 0.8, height: 1.2)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  static Widget _stat(String k, String v, double font) =>
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(
            child: Text(k,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: TextStyle(color: const Color(0xFF8A90A8), fontSize: font, height: 1.25))),
        Flexible(
            child: Text(v,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: TextStyle(color: WickColors.text, fontSize: font, height: 1.25))),
      ]);
}

/// 그림 하나를 위젯으로(테스트처럼 그림을 못 읽었으면 아무것도 안 그려요).
class SpriteBox extends StatelessWidget {
  final String name;
  final double size;
  const SpriteBox(this.name, {super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final ui.Image? img = WickSprites.current?[name];
    if (img == null) return SizedBox(width: size, height: size);
    return RawImage(image: img, width: size, height: size, fit: BoxFit.contain, filterQuality: FilterQuality.none);
  }
}
