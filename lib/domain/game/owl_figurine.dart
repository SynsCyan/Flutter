// domain 계층: 올빼미 묘지기 상점 카운터의 장식 피규어 2개
//
// 시안님이 좋아하는 두 게임을 오마주한 장식이에요(사용자 결정 12/18).
// 팔지 않는 물건이라 누르면 올빼미가 짧은 대사만 해요.
// 처음 누르면 늘 공통 대사가 나오고, 그 뒤로는 목록에서 무작위로 하나가 나와요.
import 'dart:math';

enum OwlFigurine {
  weepingCandle('우는 양초', [
    '이 녀석은 울면서 싸운다네. 눈물이 곧 무기였다지.',
    '지하실에서 주워 왔네. 어머니 얘기는 꺼내지 말게.',
    '눈물 한 방울에 방 하나가 깨끗이 비었다더군.',
  ]),
  faceLantern('얼굴 있는 랜턴', [
    '총알처럼 생겼지만 쏘진 않네. ...아마도.',
    '과거를 쏘아 없앤다는 총을 찾아 내려가던 일족이야.',
    '이 녀석 친척들이 아래층에 바글바글해. 다 똑같은 얼굴이지.',
  ]);

  /// 두 피규어 모두 처음 누르면 나오는 대사.
  static const String notForSale = '이건 비매품이야.';

  final String koreanName;
  final List<String> ownLines;
  const OwlFigurine(this.koreanName, this.ownLines);

  /// 두 번째부터 무작위로 고르는 대사 목록(공통 대사 포함).
  List<String> get lines => [notForSale, ...ownLines];

  /// 올빼미가 할 대사를 골라요. [firstTime]이면 공통 대사,
  /// 아니면 [last]와 다른 대사를 무작위로 하나 골라요.
  String pickLine(Random rng, {required bool firstTime, String? last}) {
    if (firstTime) return notForSale;
    final pool = lines.where((l) => l != last).toList();
    return pool[rng.nextInt(pool.length)];
  }
}
