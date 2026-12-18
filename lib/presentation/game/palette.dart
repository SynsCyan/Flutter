// presentation 계층: 임시 색 블록용 색깔
//
// 제미나이 그림으로 바꾸기 전까지 쓰는 색이에요.
// 어둠은 남색·청회색, 빛은 주황·노랑, 영혼은 청록(기획서 팔레트 방향).
import 'dart:ui';

class WickColors {
  WickColors._();

  static const night = Color(0xFF05070F);
  static const darkness = Color(0xF2050816);
  static const floorA = Color(0xFF283149);
  static const floorB = Color(0xFF242C42);
  static const floorLit = Color(0xFF3A4566);
  static const wall = Color(0xFF4B556E);
  static const wallTop = Color(0xFF636E8A);
  static const grave = Color(0xFF777C88);
  static const graveDark = Color(0xFF51555F);
  static const doorOpen = Color(0xFF14182A);
  static const doorClosed = Color(0xFF7A4A2A);
  static const pedestal = Color(0xFF8D8A7A);

  static const retriever = Color(0xFFE2B354);
  static const retrieverDark = Color(0xFF9C6E2A);
  static const lanternGlow = Color(0xFFFFB347);
  static const flame = Color(0xFFFF8A2A);
  static const swing = Color(0xCCFFF3D0);

  static const rat = Color(0xFF6A5650);
  static const ratKing = Color(0xFF4A3833);
  static const blob = Color(0xFFE9DDB2);
  static const wax = Color(0x88D8CFA0);
  static const danger = Color(0xFFE5484D);

  static const soul = Color(0xFF3FD0C9);
  static const soulEmpty = Color(0xFF1F4A4E);
  static const oil = Color(0xFFFFA43A);
  static const ash = Color(0xFFB8B8C0);
  static const altarStone = Color(0xFF8A8F9E);

  // 특수방
  static const chest = Color(0xFF8A5A2B);
  static const chestBand = Color(0xFFE2B354);
  static const chestOpen = Color(0xFF4A3220);
  static const springStone = Color(0xFF6E6A5E);
  static const owl = Color(0xFF7A6A86);
  static const owlEye = Color(0xFFFFD54A);
  static const spike = Color(0xFFC9CED8);
  static const spikeDown = Color(0xFF3A4258);
  static const crack = Color(0xFF151A28);
  static const pit = Color(0xFF020308);
  static const fog = Color(0x553A3450);

  // 미니맵 방 종류
  static const mapTreasure = Color(0xFFE2B354);
  static const mapShop = Color(0xFF3FD0C9);
  static const mapTrap = Color(0xFFFF8A2A);
  static const mapFog = Color(0xFFA48CC8);
  static const text = Color(0xFFF2EEE3);
}
