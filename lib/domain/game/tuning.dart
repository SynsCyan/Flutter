// domain 계층: 게임 숫자(기본값) 모음
//
// 기획서의 수치를 한곳에 모았어요. 테스트하면서 숫자만 바꾸면 돼요.
// 예) 리트리버를 더 빠르게 하고 싶으면 CharacterStats.retriever의 moveSpeed를 바꿔요.

/// 타일 한 칸의 크기(픽셀).
const double tileSize = 16;

/// 게임 화면 크기(가로 화면, 픽셀).
const double screenWidth = 320;
const double screenHeight = 180;

class Tuning {
  Tuning._();

  // ── 등불 ──
  static const double oilMax = 100;
  static const double oilDrainPerSecond = 0.5;
  static const double fearStackInterval = 3; // 기름 0일 때 3초마다 공포 1스택
  static const int fearStacksForDamage = 5; // 5스택이면 영혼 1칸 피해
  static const double soulToOil = 30; // 영혼 1칸 넣으면 기름 +30
  static const double soulHoldSeconds = 1; // 1초 길게 누르기

  // ── 불꽃 던지기(랜턴 원거리) ──
  static const double flameOilCost = 1;
  static const double flameDamage = 1;
  static const double flameRangeTiles = 4; // 여우 스태프보다 짧게
  static const double flameSpeedTilesPerSecond = 10;

  // ── 맞았을 때 ──
  static const double invulnerableSeconds = 1;
  static const double hitKnockbackPixels = 10;

  // ── 특수키: 짧은 옆걸음 (사용자 결정 12/17, 거리 1칸) ──
  static const double sidestepTiles = 1;
  static const double sidestepSeconds = 0.18;
  static const double sidestepCooldown = 0.8;

  // ── 자동 조준 ──
  static const double autoAimTiles = 5;

  // ── 떨어지는 것 ──
  static const double oilDropChance = 0.3;
  static const double oilDropAmount = 10;
  static const int ashPerEnemy = 1;
  static const int ashPerFloorBoss = 10;

  // ── 상호작용(받침대·제단·계단) 거리 ──
  static const double interactTiles = 1.4;

  // ── 1층 ──
  static const int floor1Rooms = 8; // 무기방은 빼고 셈
}
