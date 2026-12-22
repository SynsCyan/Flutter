// presentation 계층: 맨손 캐릭터 위에 무기와 손 랜턴을 겹쳐 그려요(12/22 시안님 "무기만 레이어로").
//
// - 몸: 잼민이 자세 시트를 자른 한 장짜리 그림(layer_lumen_<자세>)에서 칸 하나를 떼어 그려요.
//   자세는 무기에 따라 골라요. 한손(한손검·단검·채찍·망치), 양손(양손검·큰 도끼), 활, 스태프, 낫, 창.
// - 무기: 위쪽을 가리키는 무기 그림(wpn_*)을 쥐는 자리가 손(초록 점)에 오게 놓고 돌려요.
//   서 있을 땐 바깥으로 조금 기울이고, 공격 준비 땐 뒤로, 공격 땐 앞으로 휘둘러요.
// - 손 랜턴: 한손 자세에서만 비운 손(파랑 점)에 들어요. 양손·활·창 자세는 그림에 허리 랜턴이 있어요.
// - 위를 볼 때는 무기와 랜턴이 몸 뒤에 가려져요.
import 'dart:math' as math;
import 'dart:ui';

import '../../application/game/floor_run.dart';
import '../../domain/game/weapon.dart';
import '../../infrastructure/game/layer_data.dart';
import '../../infrastructure/game/wick_sprites.dart';

class HeroLayers {
  static final Paint _pix = Paint()..filterQuality = FilterQuality.none;

  /// 무기 -> 캐릭터 자세 시트
  static String poseFor(Weapon w) => switch (w) {
        Weapon.oneHandSword || Weapon.dagger || Weapon.whip || Weapon.oneHandHammer => 'one',
        Weapon.twoHandSword || Weapon.greatAxe => 'two',
        Weapon.bow => 'bow',
        Weapon.staff => 'staff',
        Weapon.scythe => 'scythe',
        Weapon.spear => 'spear',
      };

  /// 무기 -> 무기 그림 이름
  static String spriteFor(Weapon w) => switch (w) {
        Weapon.oneHandSword => 'sword',
        Weapon.dagger => 'dagger',
        Weapon.whip => 'whip',
        Weapon.oneHandHammer => 'hammer',
        Weapon.twoHandSword => 'greatsword',
        Weapon.greatAxe => 'axe',
        Weapon.bow => 'bow',
        Weapon.staff => 'staff',
        Weapon.scythe => 'scythe',
        Weapon.spear => 'spear',
      };

  static bool get ready => WickSprites.current?['layer_lumen_one'] != null;

  /// 캐릭터를 그려요. 그림이 없으면 false(예전 그림으로 그려요).
  /// [feet]는 발밑 가운데(화면 좌표), [moving]이면 걷는 칸을 번갈아 써요.
  static bool draw(Canvas canvas, FloorRun run, Offset feet, String dir, bool walkB, double t) {
    final sprites = WickSprites.current;
    if (sprites == null || !ready) return false;
    final p = run.player;
    // 12/22: 고른 캐릭터(루멘·엠버·실크·베른)의 시트를 써요. 그림이 없으면 루멘으로 그려요.
    var who = run.character.spriteName;
    if (sprites['layer_${who}_one'] == null) who = 'lumen';
    var pose = poseFor(p.weapon);
    if (sprites['layer_${who}_$pose'] == null) pose = p.weapon.isTwoHanded ? 'two' : 'one';
    if (sprites['layer_${who}_$pose'] == null) pose = 'one';

    String frame;
    var d = dir;
    var showWeapon = true;
    if (p.isPickingUp) {
      // 줍는 동안엔 앞을 보고 서서 든 물건을 머리 위에 보여 줘요(물건은 world_painter가 그려요).
      // 12/22 시안님 "아이템 획득할 때 캐릭터가 다른 게 나온다": 시트의 줍기 칸(위쪽 줄 마지막)은
      // 뒤돌아 무릎 꿇은 모습이라, 머리 위 물건과 같이 보면 다른 캐릭터처럼 보였어요.
      pose = 'one';
      d = 'down';
      frame = '0';
      showWeapon = false;
    } else if (p.isSidestepping) {
      frame = 'dodge';
      // 고양이 구르기 칸은 몸을 공처럼 만 모습이라 무기·랜턴을 감춰요.
      if (run.character.rolls) showWeapon = false;
      d = p.sidestepDir.x.abs() > p.sidestepDir.y.abs()
          ? (p.sidestepDir.x < 0 ? 'left' : 'right')
          : (p.sidestepDir.y < 0 ? 'up' : 'down');
    } else if (p.swingTimer > 0) {
      frame = p.swingTimer > 0.09 ? 'wind' : 'hit';
    } else {
      frame = walkB ? '1' : '0';
    }
    final hands = layerHands['$who/$pose/$d/$frame'] ?? layerHands['$who/$pose/$d/0'];
    if (hands == null) return false;

    final body = sprites['layer_${who}_$pose']!;
    final col = layerFrames.indexOf(frame), row = layerDirs.indexOf(d);
    const cw = layerCellW, ch = layerCellH;
    final topLeft = Offset((feet.dx - cw / 2).roundToDouble(), (feet.dy - ch).roundToDouble());
    final src = Rect.fromLTWH((col * cw).toDouble(), (row * ch).toDouble(), cw.toDouble(), ch.toDouble());
    final dst = topLeft & Size(cw.toDouble(), ch.toDouble());

    final behind = d == 'up';
    final weaponHand = topLeft + Offset(hands[0], hands[1]);
    final lanternHand = topLeft + Offset(hands[2], hands[3]);
    final lantern = showWeapon && pose == 'one';

    void drawWeapon() {
      if (!showWeapon) return;
      final name = spriteFor(p.weapon);
      final img = sprites['wpn_$name'];
      final grip = weaponGrips[name];
      if (img == null || grip == null) return;
      final rot = weaponRotation(p.weapon, frame, d, p.swingAngle, hands[0] < cw / 2);
      canvas.save();
      canvas.translate(weaponHand.dx, weaponHand.dy);
      canvas.rotate(rot);
      canvas.drawImage(img, Offset(-grip[0], -grip[1]), _pix);
      canvas.restore();
    }

    void drawLantern() {
      if (!lantern) return;
      final img = sprites['wpn_lantern'];
      final grip = weaponGrips['lantern'];
      if (img == null || grip == null) return;
      // 고리를 손에 걸고 살짝 흔들려요.
      canvas.save();
      canvas.translate(lanternHand.dx, lanternHand.dy);
      canvas.rotate(0.12 * math.sin(t * 5));
      canvas.drawImage(img, Offset(-grip[0], -grip[1]), _pix);
      canvas.restore();
    }

    if (behind) {
      drawWeapon();
      drawLantern();
    }
    canvas.drawImageRect(body, src, dst, _pix);
    if (!behind) {
      drawLantern();
      drawWeapon();
    }
    return true;
  }

  /// 위를 가리키는 무기 그림을 얼마나 돌릴지(라디안).
  /// [swingAngle]은 바라보는(공격하는) 방향, [leftHand]면 무기 손이 칸 왼쪽에 있어요.
  static double weaponRotation(Weapon w, String frame, String dir, double swingAngle, bool leftHand) {
    // 방향 φ를 가리키게 하려면 φ + π/2 만큼 돌려요(그림이 위쪽 -π/2를 가리켜서).
    double pointAt(double phi) => phi + math.pi / 2;
    final out = leftHand ? -1.0 : 1.0; // 바깥쪽
    final facing = switch (dir) {
      'left' => math.pi,
      'right' => 0.0,
      'up' => -math.pi / 2,
      _ => math.pi / 2,
    };
    final phi = frame == 'wind' || frame == 'hit' ? swingAngle : facing;
    switch (w) {
      case Weapon.bow:
        // 활대는 쏘는 방향과 수직으로 세워요.
        return frame == 'wind' || frame == 'hit' ? phi : 0.1 * out;
      case Weapon.spear:
        if (frame == 'wind' || frame == 'hit') return pointAt(phi);
        return 0.25 * out;
      case Weapon.staff:
        if (frame == 'hit') return pointAt(phi) * 0.5;
        return 0.05 * out;
      default:
        // 휘두르기: 왼쪽을 볼 땐 거울처럼 반대로 돌려요(준비는 위로 들고, 공격은 앞아래로).
        final s = math.cos(phi) < -0.1 ? -1.0 : 1.0;
        if (frame == 'wind') return pointAt(phi - 1.6 * s);
        if (frame == 'hit') return pointAt(phi + 0.7 * s);
        if (frame == 'dodge') return 0.9 * out;
        return (w.isTwoHanded ? 0.55 : 0.3) * out;
    }
  }

  /// 무기 받침대·머리 위로 든 무기·오른쪽 판 무기 칸에 쓰는 무기 그림 이름.
  static String? iconFor(Weapon w) {
    final n = 'wpn_${spriteFor(w)}';
    return WickSprites.current?[n] != null ? n : null;
  }
}
