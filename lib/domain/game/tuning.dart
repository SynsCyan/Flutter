// domain 계층: 게임 숫자(기본값) 모음
//
// 기획서의 수치를 한곳에 모았어요. 테스트하면서 숫자만 바꾸면 돼요.
// 예) 리트리버를 더 빠르게 하고 싶으면 CharacterStats.retriever의 moveSpeed를 바꿔요.

/// 타일 한 칸의 크기(픽셀).
const double tileSize = 16;

/// 게임 화면 크기(가로 화면, 픽셀).
/// 12/20: 방 둘레에 두꺼운 테두리 벽(위 3칸)을 보이려고 320x180에서 1.2배 넓혔어요.
/// 그만큼 캐릭터와 방이 화면에서 조금 작아 보여요(캐릭터가 크다는 12/18 후기와 같은 방향).
const double screenWidth = 384;
const double screenHeight = 216;

class Tuning {
  Tuning._();

  // ── 등불 ──
  static const double oilMax = 100;
  static const double oilDrainPerSecond = 1.0; // 셋째 테스트 후기(12/19): 0.5 → 1.0, 2배 빠르게
  static const double fearStackInterval = 3; // 기름 0일 때 3초마다 공포 1스택
  static const int fearStacksForDamage = 5; // 5스택이면 영혼 1칸 피해
  static const double soulToOil = 30; // 영혼 1칸 넣으면 기름 +30
  static const double soulHoldSeconds = 1; // 1초 길게 누르기

  // ── 불꽃 던지기(랜턴 원거리) ──
  static const double flameOilCost = 1;

  /// 스태프 불꽃이 적에게 맞으면 둘레 이 칸 안의 다른 적도 피해를 받아요(12/23).
  static const double staffSplashTiles = 1;

  /// 스태프 둘레 피해 = 캐릭터 공격력 × 이 값(엠버는 0.7)
  static const double staffSplashScale = 0.7;
  static const double flameDamage = 1;
  static const double flameRangeTiles = 4; // 여우 스태프보다 짧게
  static const double flameSpeedTilesPerSecond = 10;
  static const double flameCooldownSeconds = 1.0; // 셋째 테스트 후기(12/19): 난사 못하게 1초에 한 번(기본값)

  // ── 맞았을 때 ──
  static const double invulnerableSeconds = 1.5; // 첫 테스트 후기(12/19): 1초 → 1.5초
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

  // ── 방 정리 보상 (사용자 결정 12/19) ──
  static const double roomClearSoulChance = 0.25; // 적이 있던 방을 다 깨면 25%로 영혼 1칸

  // ── 몹이 나오는 자리 (첫 테스트 후기 12/19) ──
  static const double spawnSafeTiles = 5; // 들어온 문 앞에서 5칸 안에는 몹이 안 나와요

  // ── 문 (첫 테스트 후기 12/19) ──
  static const double doorSlackTiles = 0.9; // 문 칸에서 옆으로 0.9칸 어긋나도 문으로 들어가요

  // ── 아이템 얻는 포즈 ──
  static const double pickupPoseSeconds = 0.7;

  // ── 상호작용(받침대·제단·계단) 거리 ──
  static const double interactTiles = 1.4;

  // ── 1층 ──
  static const int floor1Rooms = 8; // 무기방은 빼고 셈

  /// 층마다 방 개수(빈 시작 방은 빼고 셈): 1층 8, 2층 9, 3층 10, 4층 11, 5층 12 (맵 구조 결정 12/19)
  static int roomsFor(int floor) => floor1Rooms + (floor - 1).clamp(0, 4);

  /// 게임 화면에서 갈 수 있는 마지막 층(12/23 2층 작업 중이라 2). 12/27 테스터 데모는 1로 돌려요.
  static const int playableFloors = 2;
  static const int floor1FogRooms = 1; // 데모 1층은 안개방 꼭 1개 (사용자 결정 12/18)
  static const double fogChance = 0.5; // 2층부터: 50%로 안개방 1개

  // ── 짙은 안개 방 ──
  static const double fogDrainMultiplier = 2; // 기름이 2배로 닳아요

  // ── 보물방 상자 (유물이 정해지기 전까지 기름·재, 기본값) ──
  static const double treasureOil = 40;
  static const int treasureAsh = 5;

  /// 2층부터 박쥐 화부: 영혼 1칸을 재 몇 개로 바꿔 주는지(기본값 12/24, 보물방 재 5보다 조금 적게)
  static const int batAshPerSoul = 4;

  // ── 함정 방 (기본값) ──
  // 첫 테스트 후기(12/19): 가시를 조금 느리게(한 번 오르내리는 시간 2초 → 2.8초)
  static const double spikePeriod = 2.8; // 가시가 한 번 오르내리는 시간
  static const double spikeUpSeconds = 1.1; // 그중 올라와 있는 시간
  static const double spikeWaveOffset = 0.35; // 옆 칸과 어긋나는 시간
  static const double crumbleDelay = 0.7; // 밟고 나서 무너지기까지
  static const double pitSeconds = 3; // 구멍이 다시 메워지기까지
  static const double trapChestOil = 30; // 보상 상자: 기름 +30 또는 재 5
  static const int trapChestAsh = 5;

  // ── 올빼미 상점 (재로 사기, 기본값) ──
  static const int shopOilPrice = 10; // 재 10 = 기름 +50
  static const int shopOilAmount = 50;
  static const int shopSoulPrice = 15; // 재 15 = 영혼 1칸 회복
  static const int shopRelicPrice = 20; // 상점 유물 1개 = 재 20 (기본값 12/19, 시안님이 정하면 바꿔요)
  static const int relicSellPrice = 5; // 데모 유물 판매 값: 모두 재 5 (사용자 결정 12/18, 본편은 유물마다 따로)

  // 유물 (데모 예시 6개, 기본값)
  static const double thickWickDrainCut = 0.15; // 두꺼운 심지: 기름 닳는 속도 -15%
  static const double bigOilCanBonus = 10; // 큰 기름통: 기름 최대치 +10
  static const int pilgrimHeartSouls = 1; // 순례자의 심장: 영혼 최대 +1칸
  static const double glassShadeVision = 0.5; // 유리 갓: 시야 +0.5칸
  static const double lightBootsSpeedUp = 0.08; // 가벼운 장화: 이동속도 +8%
  static const double ashPouchBonus = 0.2; // 재를 모으는 주머니: 얻는 재 +20%
}
