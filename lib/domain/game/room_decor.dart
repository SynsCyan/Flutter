// domain 계층: 방 장식(올빼미 상점방·보물방·빈 시작 방)
//
// 12/20 후기 "상점방과 보물방이 너무 휑해"에 맞춰 잼민이 장식 시트(12종씩)를 방에 놓아요.
// 자리는 픽셀 좌표예요(방 19×11칸, 한 칸 16픽셀). 가운데 가로줄(y 80~96)과
// 세로줄(x 144~160)은 비워서 어느 문으로 들어와도 길이 막히지 않아요.
import 'floor_map.dart';

class RoomDecor {
  /// 그림 이름(assets/sprites/ 안 파일 이름)
  final String sprite;

  /// 가운데 x, 발밑(바닥에 닿는 곳) y
  final double x;
  final double bottom;

  /// 막는 너비(0이면 밟고 지나갈 수 있어요). 높이는 발밑에서 위로 6픽셀이에요.
  final double blockWidth;

  /// 바닥에 깔리는 것(양탄자·종이)은 언제나 캐릭터 뒤에 그려요.
  final bool flat;

  const RoomDecor(this.sprite, this.x, this.bottom, {this.blockWidth = 0, this.flat = false});

  bool get solid => blockWidth > 0;

  /// (왼, 위, 오른, 아래) 막는 상자
  (double, double, double, double) get box => (x - blockWidth / 2, bottom - 6, x + blockWidth / 2, bottom);

  static const List<RoomDecor> owlShop = [
    RoomDecor('decor_owl_rug', 152, 88, flat: true),
    RoomDecor('decor_owl_papers', 110, 140, flat: true),
    RoomDecor('decor_owl_shelf', 40, 40, blockWidth: 18),
    RoomDecor('decor_owl_barrels', 72, 38, blockWidth: 18),
    RoomDecor('decor_owl_sack', 104, 34, blockWidth: 12),
    RoomDecor('decor_owl_table', 200, 40, blockWidth: 20),
    RoomDecor('decor_owl_crates', 234, 40, blockWidth: 18),
    RoomDecor('decor_owl_sign', 268, 44, blockWidth: 6),
    RoomDecor('decor_owl_candles', 32, 150, blockWidth: 10),
    RoomDecor('decor_owl_scale', 72, 152, blockWidth: 18),
    RoomDecor('decor_owl_books', 232, 152, blockWidth: 12),
    RoomDecor('decor_owl_cage', 268, 152, blockWidth: 12),
  ];

  static const List<RoomDecor> treasure = [
    RoomDecor('decor_tr_rug', 152, 87, flat: true),
    RoomDecor('decor_tr_coins_small', 100, 116, flat: true),
    RoomDecor('decor_tr_jar', 88, 150, flat: true),
    RoomDecor('decor_tr_skull', 216, 148, flat: true),
    RoomDecor('decor_tr_brazier', 122, 80, blockWidth: 10),
    RoomDecor('decor_tr_brazier', 182, 80, blockWidth: 10),
    RoomDecor('decor_tr_pillar', 28, 42, blockWidth: 12),
    RoomDecor('decor_tr_coins', 66, 40),
    RoomDecor('decor_tr_banner', 110, 38, blockWidth: 6),
    RoomDecor('decor_tr_statue', 200, 44, blockWidth: 18),
    RoomDecor('decor_tr_chain', 240, 42, blockWidth: 14),
    RoomDecor('decor_tr_vases', 274, 38, blockWidth: 16),
    RoomDecor('decor_tr_chests', 40, 152, blockWidth: 24),
    RoomDecor('decor_tr_coins_small', 256, 150, flat: true),
  ];

  /// 빈 시작 방(바둑판 한가운데, 12/23 시안님 "시작방도 새로 만들어야겠네").
  /// 잼민이 시작 방 장식(12/24): 가운데 바닥 문양(바깥 고리의 빛나는 홈 수 = 몇 층인지),
  /// 네 구석 무너진 돌담, 길 양옆 등불 기둥 넷, 위쪽에 촛대 선반과 벤치(앞에 양탄자).
  /// 문이 어느 쪽에 있어도 가운데 십자 길은 비워 둬요(바닥 문양은 밟고 지나가요).
  static List<RoomDecor> start(int floor) => [
        RoomDecor('decor_st_seal_${floor.clamp(0, 5)}', 152, 107, flat: true),
        const RoomDecor('decor_st_rug', 236, 63, flat: true),
        const RoomDecor('decor_st_ruin_tl', 26, 44, blockWidth: 18),
        const RoomDecor('decor_st_ruin_tr', 278, 44, blockWidth: 18),
        const RoomDecor('decor_st_ruin_bl', 26, 162, blockWidth: 18),
        const RoomDecor('decor_st_ruin_br', 278, 162, blockWidth: 18),
        const RoomDecor('decor_st_candles', 68, 42, blockWidth: 22),
        const RoomDecor('decor_st_bench', 236, 44, blockWidth: 28),
        const RoomDecor('decor_st_lamp', 112, 46, blockWidth: 6),
        const RoomDecor('decor_st_lamp', 192, 46, blockWidth: 6),
        const RoomDecor('decor_st_lamp', 112, 160, blockWidth: 6),
        const RoomDecor('decor_st_lamp', 192, 160, blockWidth: 6),
      ];

  /// 2층부터 올빼미 상점방 왼쪽 아래 구석에 박쥐 화부가 앉아 있어요(잼민이 12/24).
  /// 그 자리에 있던 촛대·저울은 빼고, 옆에 뼈 항아리 조각을 깔아요.
  /// 'bat_idle_0'은 그릴 때 움직이는 그림(눈 깜빡임·말하기·영혼 넣기)으로 바꿔 그려요.
  static const String batSprite = 'bat_idle_0';
  static const double batX = 50, batBottom = 156;
  static final List<RoomDecor> owlShopWithBat = [
    for (final d in owlShop)
      if (d.sprite != 'decor_owl_candles' && d.sprite != 'decor_owl_scale') d,
    const RoomDecor('bat_rubble', 84, 158, flat: true),
    const RoomDecor(batSprite, batX, batBottom, blockWidth: 26),
  ];

  static List<RoomDecor> forRoom(RoomType type, {int floor = 1}) => switch (type) {
        RoomType.owlShop => floor >= 2 ? owlShopWithBat : owlShop,
        RoomType.treasure => treasure,
        RoomType.start => start(floor),
        _ => const [],
      };
}
