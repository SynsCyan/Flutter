// presentation 계층: 인트로 배경 그림 (밤의 묘지, 묘지 문, 등불 든 주인공)
//
// 모든 그림은 이 파일의 코드로 직접 그려요. 외부 그림 파일은 쓰지 않아요.
// 도화지 크기는 가로 192칸 x 세로 108칸이에요.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pixel/pixel_canvas.dart';

const int artW = 192;
const int artH = 108;

/// 색 모음 (밤 분위기의 남색·보라 계열 + 등불의 주황색)
class Palette {
  static const sky = [
    Color(0xFF07081A),
    Color(0xFF0C0E26),
    Color(0xFF131536),
    Color(0xFF1B1C45),
    Color(0xFF262452),
  ];
  static const star = Color(0xFFCFD3FF);
  static const starDim = Color(0xFF6E73B0);
  static const moon = Color(0xFFEDE6C8);
  static const moonShade = Color(0xFFB9B092);
  static const hillFar = Color(0xFF141530);
  static const hillNear = Color(0xFF0E0F24);
  static const silhouette = Color(0xFF08081A);
  static const stoneLight = Color(0xFF656C8E);
  static const stone = Color(0xFF444A6C);
  static const stoneDark = Color(0xFF2C304D);
  static const stoneDarkest = Color(0xFF1A1C33);
  static const gateInside = Color(0xFF05050D);
  static const iron = Color(0xFF16172B);
  static const ironLight = Color(0xFF2E2F4A);
  static const ground = Color(0xFF0F1024);
  static const groundLight = Color(0xFF181A34);
  static const path = Color(0xFF1E2040);
  static const grass = Color(0xFF1A2B33);
  static const moss = Color(0xFF2B4A44);
  static const outline = Color(0xFF07060F);
  static const cloak = Color(0xFF2E2749);
  static const cloakShade = Color(0xFF1C1732);
  static const cloakLight = Color(0xFF473D6B);
  static const fur = Color(0xFFD0582A);
  static const furShade = Color(0xFF8E3A1E);
  static const furWhite = Color(0xFFF2E4CC);
  static const eye = Color(0xFF1A0C0A);
  static const nose = Color(0xFF140A0A);
  static const earInner = Color(0xFF4E1C14);
  static const hood = Color(0xFF3B3259);
  static const boots = Color(0xFF141019);
  static const lanternMetal = Color(0xFF6B5540);
  static const lanternDark = Color(0xFF3A2C22);
  static const lanternGlass = Color(0xFF2A2030);
  static const flameOuter = Color(0xFFFF8A33);
  static const flameMid = Color(0xFFFFC75A);
  static const flameCore = Color(0xFFFFF4CC);
  static const fog = Color(0xFF8A8FC9);
}

/// 등불이 매달린 위치(불꽃 가운데). 빛 효과의 중심이에요.
const int lanternX = 47;
const int lanternY = 95;

/// 주인공 그림 (오른쪽을 보고 선 붉은 여우, 후드는 등 뒤로 내림)
/// o 테두리, r 여우 털, R 털 그늘, w 흰 털(주둥이·가슴), e 눈, n 코, i 귓속,
/// h 뒤로 내린 후드, c 망토, d 망토 그림자, l 망토 밝은 곳, b 신발
const List<String> _hero = [
  '...o....o........',
  '..oRo..oro.......',
  '..oiRo.oiro......',
  '..orrrrrrrro.....',
  '..orrrrrrrrro....',
  '..orrrrrrerrro...',
  '..oRrrrrrrrwwwo..',
  '..oRRrrrrwwwwwno.',
  '...oRRrrwwwwwoo..',
  '...ohhRwwwwoo....',
  '..ohhhhcwwwco....',
  'odhhhhccwcclooooo',
  'odddhcccccclllllr',
  'odddcccccccoooooo',
  'oddddcccccclo....',
  'oddddccccccclo...',
  'odddddcccccclo...',
  'odddddccccccclo..',
  'oddddddcccccclo..',
  'oddddddccccccclo.',
  'odddddddcccccclo.',
  'odddddddccccccco.',
  'oddddddddcccccco.',
  '.oddddddddcccco..',
  '..oooooooooooo...',
  '....obbo..obbo...',
  '....obbo..obbo...',
  '....oooo..oooo...',
];

/// 망토 아래로 삐져나온 여우 꼬리 (끝은 흰 털)
const List<String> _tail = [
  '...oooo',
  '.oorrrr',
  'owwrrrr',
  'owwrRRR',
  '.oowRRo',
  '...ooo.',
];

const int heroX = 29;
const int heroY = 77;

Color? _heroColor(String ch) {
  switch (ch) {
    case 'o':
      return Palette.outline;
    case 'c':
      return Palette.cloak;
    case 'd':
      return Palette.cloakShade;
    case 'l':
      return Palette.cloakLight;
    case 'r':
      return Palette.fur;
    case 'R':
      return Palette.furShade;
    case 'w':
      return Palette.furWhite;
    case 'e':
      return Palette.eye;
    case 'n':
      return Palette.nose;
    case 'i':
      return Palette.earInner;
    case 'h':
      return Palette.hood;
    case 'b':
      return Palette.boots;
  }
  return null;
}

int _farHillY(int x) =>
    (44 - x * 5 / artW + 3 * math.sin(x / 21) + 1.5 * math.sin(x / 7)).round();

int _groundY(int x) => (88 + 1.2 * math.sin(x / 9) + math.sin(x / 4.3)).round();

/// 움직이지 않는 배경 전체를 그려요. (한 번만 그려 두고 계속 재사용해요)
void paintStaticScene(PixelCanvas pc) {
  _paintSky(pc);
  _paintMoon(pc, 168, 15, 8);
  _paintStars(pc);
  _paintFarHill(pc);
  _paintDeadTree(pc, 9, 41);
  _paintMausoleum(pc);
  _paintGround(pc);
  _paintForegroundGraves(pc);
  _paintHero(pc);
  _paintLanternFrame(pc);
}

void _paintSky(PixelCanvas pc) {
  const bandH = 13;
  const blend = 4;
  final colors = Palette.sky;
  for (var y = 0; y < 72; y++) {
    final band = (y ~/ bandH).clamp(0, colors.length - 1);
    final inBand = y % bandH;
    final base = colors[band];
    final next = colors[math.min(band + 1, colors.length - 1)];
    if (inBand < bandH - blend || band == colors.length - 1) {
      pc.rect(0, y, artW, 1, base);
    } else {
      final amount = (inBand - (bandH - blend) + 1) / (blend + 1);
      for (var x = 0; x < artW; x++) {
        pc.px(x, y, ditherOn(x, y, amount) ? next : base);
      }
    }
  }
}

void _paintMoon(PixelCanvas pc, int cx, int cy, int r) {
  for (var y = -r; y <= r; y++) {
    for (var x = -r; x <= r; x++) {
      final inMoon = x * x + y * y <= r * r;
      final cut = (x + 4) * (x + 4) + (y + 2) * (y + 2) <= (r - 1) * (r - 1);
      if (inMoon && !cut) {
        final shade = x < 2 && y > 2;
        pc.px(cx + x, cy + y, shade ? Palette.moonShade : Palette.moon);
      }
    }
  }
}

/// 반짝이지 않는 별 (반짝이는 별은 paintTwinkles에서 그려요)
void _paintStars(PixelCanvas pc) {
  for (var i = 0; i < 46; i++) {
    final x = (hashRandom(i * 3 + 1) * artW).floor();
    final y = (hashRandom(i * 3 + 2) * 38).floor();
    if ((x - 166).abs() < 12 && (y - 15).abs() < 12) continue;
    final bright = hashRandom(i * 3 + 3) > 0.7;
    pc.px(x, y, bright ? Palette.star : Palette.starDim);
  }
}

/// 별 몇 개가 시간에 따라 반짝여요.
void paintTwinkles(PixelCanvas pc, double t) {
  for (var i = 0; i < 7; i++) {
    final x = 6 + (hashRandom(i * 7 + 50) * (artW - 12)).floor();
    final y = 3 + (hashRandom(i * 7 + 51) * 30).floor();
    if ((x - 166).abs() < 12 && (y - 15).abs() < 12) continue;
    final phase = hashRandom(i * 7 + 52) * 6.28;
    final s = math.sin(t * 1.7 + phase);
    if (s > 0.55) {
      pc.px(x, y, Palette.star);
      if (s > 0.85) {
        pc.px(x - 1, y, Palette.starDim);
        pc.px(x + 1, y, Palette.starDim);
        pc.px(x, y - 1, Palette.starDim);
        pc.px(x, y + 1, Palette.starDim);
      }
    }
  }
}

void _paintFarHill(PixelCanvas pc) {
  for (var x = 0; x < artW; x++) {
    final top = _farHillY(x);
    pc.rect(x, top, 1, artH - top, Palette.hillFar);
  }
  // 언덕 위 십자가와 묘비 (스케치 위쪽 줄)
  for (final cx in [26, 52, 70, 182]) {
    _cross(pc, cx, _farHillY(cx), Palette.silhouette, small: cx == 70);
  }
  for (final gx in [38, 186]) {
    final top = _farHillY(gx);
    pc.rect(gx - 2, top - 4, 5, 4, Palette.silhouette);
    pc.rect(gx - 1, top - 5, 3, 1, Palette.silhouette);
  }
}

void _cross(PixelCanvas pc, int x, int baseY, Color c, {bool small = false}) {
  final h = small ? 6 : 9;
  pc.rect(x, baseY - h, 1, h, c);
  pc.rect(x - 2, baseY - h + 2, 5, 1, c);
  if (!small) pc.rect(x, baseY - h - 1, 1, 1, c);
}

void _paintDeadTree(PixelCanvas pc, int x, int baseY) {
  const c = Palette.silhouette;
  pc.rect(x, baseY - 22, 2, 22, c);
  pc.rect(x - 1, baseY - 3, 4, 3, c);
  pc.line(x, baseY - 14, x - 6, baseY - 20, c);
  pc.line(x - 4, baseY - 18, x - 5, baseY - 24, c);
  pc.line(x + 1, baseY - 17, x + 8, baseY - 24, c);
  pc.line(x + 5, baseY - 21, x + 9, baseY - 21, c);
  pc.line(x + 1, baseY - 22, x + 3, baseY - 28, c);
  pc.line(x, baseY - 9, x - 4, baseY - 11, c);
}

/// 가운데의 큰 묘지 건물 (기둥 두 개 + 아치 모양 철문)
void _paintMausoleum(PixelCanvas pc) {
  const left = 78;
  const right = 176;
  const center = (left + right) ~/ 2; // 127
  const wallTop = 40;
  const baseY = 86;

  // 뒷벽 (돌을 쌓은 벽)
  pc.rect(left + 10, wallTop, right - left - 20, baseY - wallTop,
      Palette.stoneDark);
  for (var y = wallTop + 2; y < baseY; y += 4) {
    pc.rect(left + 10, y, right - left - 20, 1, Palette.stoneDarkest);
    final shift = ((y ~/ 4) % 2) * 4;
    for (var x = left + 12 + shift; x < right - 10; x += 8) {
      pc.px(x, y + 1, Palette.stoneDarkest);
      pc.px(x, y + 2, Palette.stoneDarkest);
    }
  }

  // 지붕: 가운데가 둥글게 솟은 돌 처마
  for (var x = left + 4; x <= right - 4; x++) {
    final k = (x - center) / ((right - left) / 2);
    final top = (32 - 9 * (1 - k * k)).round();
    pc.rect(x, top, 1, wallTop - top + 1, Palette.stone);
    pc.px(x, top, Palette.stoneLight);
    pc.px(x, wallTop + 1, Palette.stoneDarkest);
  }
  // 처마 아래 띠
  pc.rect(left + 4, wallTop - 3, right - left - 7, 1, Palette.stoneDark);
  // 가운데 쐐기돌
  pc.rect(center - 2, 21, 5, 6, Palette.stoneLight);
  pc.rect(center - 1, 22, 3, 4, Palette.stone);

  // 철문 아치 구멍
  const gateL = 108;
  const gateR = 146;
  const gateR2 = (gateR - gateL) ~/ 2; // 반지름 19
  const gateCx = (gateL + gateR) ~/ 2;
  const archY = 62;
  // 아치 테두리 돌
  for (var y = archY - gateR2 - 3; y <= archY; y++) {
    for (var x = gateL - 3; x <= gateR + 3; x++) {
      final d = math.sqrt(math.pow(x - gateCx, 2) + math.pow(y - archY, 2));
      if (d <= gateR2 + 3 && d > gateR2) {
        pc.px(x, y, d > gateR2 + 2 ? Palette.stoneDarkest : Palette.stone);
      }
    }
  }
  pc.rect(gateL - 3, archY, 3, baseY - archY, Palette.stone);
  pc.rect(gateR + 1, archY, 3, baseY - archY, Palette.stone);
  // 문 안쪽 어둠
  for (var y = archY - gateR2; y < baseY; y++) {
    for (var x = gateL; x <= gateR; x++) {
      final inside = y >= archY ||
          math.pow(x - gateCx, 2) + math.pow(y - archY, 2) <= gateR2 * gateR2;
      if (inside) pc.px(x, y, Palette.gateInside);
    }
  }
  // 쇠창살
  for (var x = gateL + 2; x < gateR; x += 4) {
    for (var y = archY - gateR2; y < baseY; y++) {
      final inside = y >= archY ||
          math.pow(x - gateCx, 2) + math.pow(y - archY, 2) <= gateR2 * gateR2;
      if (inside) pc.px(x, y, Palette.iron);
    }
    // 창살 끝의 뾰족한 장식
    final tipY = archY -
        math
            .sqrt(math.max(0, gateR2 * gateR2 - math.pow(x - gateCx, 2)))
            .round() +
        2;
    pc.px(x, tipY, Palette.ironLight);
  }
  for (final y in [68, 78]) {
    pc.rect(gateL, y, gateR - gateL + 1, 1, Palette.iron);
    pc.rect(gateL, y - 1, gateR - gateL + 1, 1, Palette.ironLight);
  }
  // 가운데 자물쇠 고리
  pc.rect(gateCx - 1, 72, 3, 3, Palette.ironLight);

  // 문 양옆의 작은 기둥
  for (final px0 in [98, 152]) {
    pc.rect(px0, 44, 5, baseY - 44, Palette.stone);
    pc.rect(px0 + 4, 44, 1, baseY - 44, Palette.stoneLight);
    pc.rect(px0 - 1, 43, 7, 2, Palette.stoneLight);
    pc.rect(px0 - 1, baseY - 3, 7, 3, Palette.stoneDark);
  }

  // 큰 기둥 두 개 (왼쪽 기둥 위에는 둥근 항아리, 오른쪽 위에는 불 꺼진 화로)
  _bigPillar(pc, left, 30, baseY);
  _bigPillar(pc, right - 11, 30, baseY);
  _urn(pc, left + 5, 29);
  _brazier(pc, right - 6, 29);

  // 계단
  pc.rect(left - 2, baseY, right - left + 5, 2, Palette.stone);
  pc.rect(left - 2, baseY, right - left + 5, 1, Palette.stoneLight);
  pc.rect(left - 5, baseY + 2, right - left + 11, 2, Palette.stoneDark);

  // 이끼와 금
  for (final p in const [
    [84, 70],
    [85, 71],
    [83, 72],
    [171, 60],
    [172, 61],
    [100, 80],
    [155, 50],
  ]) {
    pc.px(p[0], p[1], Palette.moss);
  }
  pc.line(166, 52, 168, 57, Palette.stoneDarkest);
  pc.line(168, 57, 167, 61, Palette.stoneDarkest);
  pc.line(84, 46, 86, 50, Palette.stoneDarkest);
}

void _bigPillar(PixelCanvas pc, int x, int top, int bottom) {
  const w = 11;
  pc.rect(x, top + 3, w, bottom - top - 3, Palette.stone);
  pc.rect(
      x + w - 2, top + 3, 2, bottom - top - 3, Palette.stoneLight); // 달빛 받는 쪽
  pc.rect(x, top + 3, 1, bottom - top - 3, Palette.stoneDark);
  for (var gx = x + 3; gx < x + w - 2; gx += 3) {
    pc.rect(gx, top + 6, 1, bottom - top - 12, Palette.stoneDark); // 기둥 홈
  }
  pc.rect(x - 2, top, w + 4, 3, Palette.stoneLight);
  pc.rect(x - 2, top + 2, w + 4, 1, Palette.stoneDark);
  pc.rect(x - 1, bottom - 4, w + 2, 4, Palette.stoneLight);
  pc.rect(x - 1, bottom - 1, w + 2, 1, Palette.stoneDark);
}

void _urn(PixelCanvas pc, int cx, int baseY) {
  pc.rect(cx - 2, baseY - 1, 5, 1, Palette.stoneDark);
  pc.rect(cx - 1, baseY - 2, 3, 1, Palette.stone);
  pc.disc(cx, baseY - 6, 3, Palette.stone);
  pc.rect(cx + 1, baseY - 8, 2, 4, Palette.stoneLight);
  pc.rect(cx - 2, baseY - 10, 5, 1, Palette.stoneLight);
  pc.rect(cx - 1, baseY - 11, 3, 1, Palette.stone);
}

void _brazier(PixelCanvas pc, int cx, int baseY) {
  pc.rect(cx - 1, baseY - 3, 3, 3, Palette.stone);
  pc.rect(cx - 4, baseY - 5, 9, 2, Palette.stoneLight);
  pc.rect(cx - 3, baseY - 6, 7, 1, Palette.stoneDark);
  pc.px(cx - 1, baseY - 7, Palette.stoneDarkest);
  pc.px(cx + 1, baseY - 7, Palette.stoneDarkest);
}

void _paintGround(PixelCanvas pc) {
  for (var x = 0; x < artW; x++) {
    final top = _groundY(x);
    pc.rect(x, top, 1, artH - top, Palette.ground);
    pc.px(x, top, Palette.groundLight);
  }
  // 묘지 문으로 이어지는 길
  for (var y = 90; y < artH; y++) {
    final k = (y - 90) / (artH - 90);
    final l = (116 - 18 * k).round();
    final r = (138 + 18 * k).round();
    pc.rect(l, y, r - l, 1, Palette.path);
  }
  for (var i = 0; i < 18; i++) {
    final x = 100 + (hashRandom(i + 300) * 56).floor();
    final y = 92 + (hashRandom(i + 400) * 15).floor();
    pc.px(x, y, Palette.ground);
  }
  // 풀
  for (var i = 0; i < 60; i++) {
    final x = (hashRandom(i + 500) * artW).floor();
    if (x > 112 && x < 142) continue;
    final y = _groundY(x);
    pc.px(x, y - 1, Palette.grass);
    if (hashRandom(i + 600) > 0.5) pc.px(x + 1, y - 2, Palette.grass);
  }
}

void _paintForegroundGraves(PixelCanvas pc) {
  // 왼쪽 앞 작은 묘비
  _tomb(pc, 64, 99, 7, 9);
  _cross(pc, 74, 101, Palette.stoneDarkest);
  // 오른쪽 앞 묘비들
  _tomb(pc, 178, 98, 9, 11);
  _tomb(pc, 166, 102, 6, 7);
  _cross(pc, 188, 100, Palette.stoneDarkest);
  _cross(pc, 90, 98, Palette.stoneDarkest, small: true);
}

void _tomb(PixelCanvas pc, int x, int baseY, int w, int h) {
  final top = baseY - h;
  pc.rect(x, top + 2, w, h - 2, Palette.stoneDark);
  pc.rect(x + 1, top + 1, w - 2, 1, Palette.stoneDark);
  pc.rect(x + 2, top, w - 4, 1, Palette.stoneDark);
  pc.rect(x + w - 1, top + 2, 1, h - 2, Palette.stone);
  pc.rect(x + 2, top + 4, w - 4, 1, Palette.stoneDarkest);
  pc.rect(x - 1, baseY, w + 2, 1, Palette.hillNear);
}

void _paintHero(PixelCanvas pc) {
  // 발밑 그림자
  pc.rect(heroX - 3, heroY + _hero.length - 1, 20, 2, Palette.outline);
  void sprite(List<String> rows, int x0, int y0) {
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        final color = _heroColor(row[c]);
        if (color != null) pc.px(x0 + c, y0 + r, color);
      }
    }
  }

  sprite(_tail, heroX - 6, heroY + 18); // 꼬리를 먼저 그리고
  sprite(_hero, heroX, heroY); // 그 위에 몸을 그려요
}

/// 등불 틀 (불이 켜지기 전에도 보여요)
void _paintLanternFrame(PixelCanvas pc) {
  const hx = heroX + 17; // 손 끝
  const hy = heroY + 12;
  pc.px(hx, hy, Palette.lanternMetal);
  pc.px(hx + 1, hy, Palette.lanternMetal);
  pc.rect(lanternX, hy + 1, 1, 2, Palette.lanternDark); // 고리
  pc.rect(lanternX - 2, lanternY - 4, 5, 1, Palette.lanternMetal); // 뚜껑
  pc.rect(lanternX - 1, lanternY - 5, 3, 1, Palette.lanternMetal);
  pc.rect(lanternX - 2, lanternY - 3, 1, 6, Palette.lanternDark); // 옆 테두리
  pc.rect(lanternX + 2, lanternY - 3, 1, 6, Palette.lanternDark);
  pc.rect(lanternX - 1, lanternY - 3, 3, 6, Palette.lanternGlass); // 유리
  pc.rect(lanternX - 2, lanternY + 3, 5, 1, Palette.lanternMetal); // 바닥
}

/// 등불 불꽃과 주변 빛. [power]는 0(꺼짐)~1(완전히 켜짐)
void paintLanternLight(PixelCanvas pc, double t, double power) {
  if (power <= 0) return;
  final flicker = math.sin(t * 9.0) * 0.5 + math.sin(t * 23.0 + 1.3) * 0.3;
  final radius = (24 + flicker * 1.6) * (0.4 + 0.6 * power);
  final r = radius.ceil();
  for (var dy = -r; dy <= r; dy++) {
    for (var dx = -r; dx <= r; dx++) {
      final d = math.sqrt(dx * dx + dy * dy) / radius;
      if (d >= 1) continue;
      // 빛 세기를 6단계로 끊어서 도트 게임 느낌의 둥근 띠를 만들어요.
      final raw = (1 - d) * (1 - d) * power;
      final level = (raw * 6).floor() / 6;
      if (level <= 0) continue;
      final x = lanternX + dx;
      final y = lanternY + dy;
      if (x < 0 || y < 0 || x >= artW || y >= artH) continue;
      final k = level;
      pc.glowPx(
        x,
        y,
        Color.fromARGB(
            255, (190 * k).round(), (110 * k).round(), (38 * k).round()),
      );
    }
  }
  // 유리 속 불꽃
  final tall = flicker > 0.2;
  pc.rect(lanternX - 1, lanternY - 1, 3, 3,
      Palette.flameOuter.withValues(alpha: power));
  pc.rect(lanternX, lanternY - (tall ? 3 : 2), 1, tall ? 5 : 4,
      Palette.flameMid.withValues(alpha: power));
  pc.px(lanternX, lanternY, Palette.flameCore.withValues(alpha: power));
}

/// 땅 위를 천천히 흘러가는 안개
void paintFog(PixelCanvas pc, double t, double amount) {
  if (amount <= 0) return;
  for (var layer = 0; layer < 2; layer++) {
    final speed = layer == 0 ? 2.2 : -1.4;
    final baseY = layer == 0 ? 84 : 93;
    for (var y = baseY; y < baseY + 7; y++) {
      for (var x = 0; x < artW; x++) {
        final wave = math.sin((x + t * speed) / 13 + layer * 2) * 0.5 +
            math.sin((x - t * speed * 0.7) / 5.3 + y) * 0.25;
        final v = (wave + 0.2) * (1 - (y - baseY - 3).abs() / 4) * 0.5 * amount;
        if (ditherOn(x + layer * 2, y, v)) {
          pc.px(x, y, Palette.fog.withValues(alpha: 0.18));
        }
      }
    }
  }
}
