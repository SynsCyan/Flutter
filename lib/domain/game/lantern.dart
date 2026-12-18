// domain 계층: 등불(기름, 시야, 공포 스택)
//
// - 기름은 0~100, 1초에 0.5씩 줄어요.
// - 기름이 많을수록 멀리 보여요(70 이상 6칸, 30~69 5칸, 1~29 3칸, 0이면 2칸).
//   12/18: 방이 화면 한 장으로 커져서 빛을 기획서 기본값(6칸)으로 넓혔어요. 예전엔 3/2.5/1.5/1칸.
// - 기름이 0이면 3초마다 공포 1스택. 5스택이 되면 영혼 1칸 피해 뒤 0으로.
// - 기름을 다시 채우면 쌓인 스택이 모두 사라져요.
import 'tuning.dart';

class Lantern {
  double oil;
  int fearStacks = 0;
  double _fearTimer = 0;

  /// 기름 최대치. 유물 '큰 기름통'이 늘려요.
  double maxOil = Tuning.oilMax;

  /// 기름이 닳는 배율. 유물 '두꺼운 심지'가 줄여요.
  double drainScale = 1;

  /// 시야에 더하는 칸 수. 유물 '유리 갓'이 늘려요.
  double visionBonus = 0;

  Lantern({this.oil = Tuning.oilMax});

  bool get isFull => oil >= maxOil;

  bool get isEmpty => oil <= 0;

  /// 지금 보이는 거리(칸).
  double get visionTiles => _baseVisionTiles + visionBonus;

  double get _baseVisionTiles {
    if (oil >= 70) return 6;
    if (oil >= 30) return 5;
    if (oil > 0) return 3;
    return 2;
  }

  /// 기름이 거의 떨어져서 빛이 깜빡이는지.
  bool get flickering => oil < 30;

  /// 시간이 흐를 때 불러요. 공포 스택 때문에 영혼을 잃어야 하면 true를 돌려줘요.
  bool tick(double dt, {double drainMultiplier = 1}) {
    if (oil > 0) {
      oil = (oil - Tuning.oilDrainPerSecond * drainMultiplier * drainScale * dt)
          .clamp(0, maxOil);
      return false;
    }
    _fearTimer += dt;
    if (_fearTimer >= Tuning.fearStackInterval) {
      _fearTimer -= Tuning.fearStackInterval;
      fearStacks++;
      if (fearStacks >= Tuning.fearStacksForDamage) {
        fearStacks = 0;
        return true;
      }
    }
    return false;
  }

  /// 기름 채우기. 조금이라도 채우면 공포 스택이 사라져요.
  void refill(double amount) {
    if (amount <= 0) return;
    oil = (oil + amount).clamp(0, maxOil);
    fearStacks = 0;
    _fearTimer = 0;
  }

  void fill() => refill(maxOil);

  /// 불꽃 던지기. 기름이 모자라면 false.
  bool spendForFlame() {
    if (oil < Tuning.flameOilCost) return false;
    oil -= Tuning.flameOilCost;
    return true;
  }
}
