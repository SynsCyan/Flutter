// domain 계층: 특수방 규칙 (보물방·올빼미 상점방·함정 방·짙은 안개 방)
//
// 매 층 꼭 나오는 방(사용자 결정 12/18): 올빼미 상점방, 보물방, 함정 방, 보스방.
// 데모 1층에는 짙은 안개 방도 꼭 1개 넣어요(사용자 결정 12/18).
// 숫자는 모두 기본값이라 Tuning에서 바꿀 수 있어요.
import 'dart:math';

import 'tuning.dart';

/// 함정 방 끝에서 나오는 것(50:50, 기본값).
enum TrapLoot {
  oilSpring('기름 샘'),
  rewardChest('보상 상자');

  final String koreanName;
  const TrapLoot(this.koreanName);

  static TrapLoot roll(Random rng) =>
      rng.nextBool() ? TrapLoot.oilSpring : TrapLoot.rewardChest;
}

/// 올빼미 묘지기가 재를 받고 파는 것(기본값).
/// 올빼미는 수집가라서 플레이어가 가진 유물을 재로 사들이기도 해요(FloorRun.sellRelic).
/// 유물 팔기(영혼 1칸 = 유물 1개)와 열쇠는 본편에서 넣어요.
enum ShopItem {
  oil('기름 +${Tuning.shopOilAmount}', Tuning.shopOilPrice),
  soulShard('영혼 조각 (영혼 1칸 회복)', Tuning.shopSoulPrice);

  final String koreanName;
  final int price; // 재
  const ShopItem(this.koreanName, this.price);
}

/// 함정 방의 가시: 칸마다 시간을 조금씩 어긋나게 해서 물결처럼 올라와요.
class SpikeTimer {
  SpikeTimer._();

  static bool isUp(double time, int x) {
    final t = (time + x * Tuning.spikeWaveOffset) % Tuning.spikePeriod;
    return t < Tuning.spikeUpSeconds;
  }
}
