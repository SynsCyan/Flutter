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
  /// 잼민이 시작 방 그림이 오기 전까지 지금 있는 장식으로 쉼터처럼 꾸며요: 가운데 양탄자,
  /// 네 구석 기둥, 길 양옆 화로 넷. 문이 어느 쪽에 있어도 가운데 십자 길은 비워 둬요.
  static const List<RoomDecor> start = [
    RoomDecor('decor_tr_rug', 152, 87, flat: true),
    RoomDecor('decor_tr_pillar', 28, 42, blockWidth: 12),
    RoomDecor('decor_tr_pillar', 276, 42, blockWidth: 12),
    RoomDecor('decor_tr_pillar', 28, 160, blockWidth: 12),
    RoomDecor('decor_tr_pillar', 276, 160, blockWidth: 12),
    RoomDecor('decor_tr_brazier', 110, 66, blockWidth: 10),
    RoomDecor('decor_tr_brazier', 194, 66, blockWidth: 10),
    RoomDecor('decor_tr_brazier', 110, 132, blockWidth: 10),
    RoomDecor('decor_tr_brazier', 194, 132, blockWidth: 10),
  ];

  static List<RoomDecor> forRoom(RoomType type) => switch (type) {
        RoomType.owlShop => owlShop,
        RoomType.treasure => treasure,
        RoomType.start => start,
        _ => const [],
      };
}
