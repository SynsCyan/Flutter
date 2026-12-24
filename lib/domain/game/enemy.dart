// domain 계층: 적과 1층 보스의 움직임 규칙
//
// - 그을음 쥐: 체력 1, 다가오다가 가까우면 잠깐 멈췄다가 빠르게 돌진해요.
// - 촛농 덩어리: 체력 3, 느리게 따라오고 지나간 자리에 촛농을 남겨요(밟으면 느려짐).
// - 그을음 쥐 왕(1층 보스): 체력 12. 1.5초 웅크려 신호를 준 뒤 크게 돌진하고,
//   작은 쥐가 없으면 1마리를 불러요. 튜토리얼보다 조금 어려운 정도예요.
//
// 2층(12/24, 잼민이 그림):
// - 해골 파수꾼: 체력 3. 2.5~4.5칸 거리를 지키며 옆으로 걷다가, 뼈를 들어 신호를 주고 던져요.
//   너무 가까우면 뒤로 물러나요.
// - 그림자 나방: 체력 2. 등불 빛을 따라 날아와 곁에 붙으면 기름을 빨아가요(몸에 닿아도 영혼은 안 깎여요).
//   특성 '나방 분가루'가 있으면 3.5칸 안으로 다가오지 않아요.
// - 촛농 거인(2층 보스): 체력 35. 따라오며 촛농을 흘리고, 2.8초마다 둘 중 하나를 번갈아 해요.
//   · 내려치기: 두 팔을 들어(1.1초 신호) 내려쳐서 둘레에 큰 촛농 웅덩이를 만들고 촛농 덩이 3개를 던져요.
//     내려칠 때 2.2칸 안이면 맞아요.
//   · 돌진 → 내려치기 연계(12/24 시안님 "돌진을 줘야겠어", "돌진하고 찍는공격 연계되게 해줘"):
//     몸을 움츠려(0.9초 신호) 주인공 쪽으로 초당 6칸, 최대 1초 달려요. 벽에 부딪히면 촛농이 튀고 0.4초 휘청여요.
//     달리기가 끝나면 바로 두 팔을 들어(0.7초 신호, 혼자 내려칠 때보다 짧음) 그 자리에서 내려쳐요.
//   체력이 절반 아래로 내려가면 더 빨라지고(1.0 → 1.3칸/초) 쉬는 시간이 짧아져요(2.8 → 2.0초).
//
// 적은 "어디로 움직이고 싶은지"만 정하고, 벽에 부딪히는 처리는 EnemyWorld가 해요.
import 'dart:math';

import 'geometry.dart';
import 'tuning.dart';

enum EnemyKind {
  // 그을음 쥐만 2.4 → 2칸/초로 낮췄어요(사용자 결정 12/19). 나머지 속도는 그대로예요.
  sootRat('그을음 쥐', hp: 1, radius: 5, tilesPerSecond: 2),
  waxBlob('촛농 덩어리', hp: 3, radius: 6, tilesPerSecond: 1.0),
  sootRatKing('그을음 쥐 왕', hp: 12, radius: 12, tilesPerSecond: 1.3),
  skeletonGuard('해골 파수꾼', hp: 3, radius: 5, tilesPerSecond: 1.4),
  shadowMoth('그림자 나방', hp: 2, radius: 5, tilesPerSecond: 2.2),
  // 12/24 시안님 "2층보스는 버프": 체력 25 → 35, 속도 0.8 → 1.0칸/초, 돌진 추가
  waxGiant('촛농 거인', hp: 35, radius: 13, tilesPerSecond: 1.0);

  /// 돌진 속도(칸/초).
  static const double ratDashTiles = 7;
  static const double kingChargeTiles = 8;

  final String koreanName;
  final double hp;
  final double radius; // 픽셀
  final double tilesPerSecond;

  const EnemyKind(this.koreanName, {required this.hp, required this.radius, required this.tilesPerSecond});

  bool get isBoss => this == EnemyKind.sootRatKing || this == EnemyKind.waxGiant;

  /// 몸에 닿으면 영혼이 깎이는지(나방은 기름만 빨아가요).
  bool get hurtsOnTouch => this != EnemyKind.shadowMoth;

  /// 하늘을 나는지(촛농 웅덩이에 느려지지 않아요).
  bool get flies => this == EnemyKind.shadowMoth;

  /// 해골 파수꾼이 지키는 거리(칸)와 뼈를 던지는 간격(초)
  static const double skeletonNearTiles = 2.5, skeletonFarTiles = 4.5;
  static const double boneTilesPerSecond = 4.5;

  /// 나방이 기름을 빠는 빠르기(초마다)와 빠는 거리(칸)
  static const double mothDrainPerSecond = 6, mothDrainTiles = 1.3, mothAvoidTiles = 3.5;

  /// 촛농 거인이 내려칠 때 맞는 거리(칸), 돌진 속도(칸/초)
  static const double giantSlamTiles = 2.2;
  static const double giantChargeTiles = 6;

  /// 돌진 뒤 내려치기 신호 시간(초). 돌진이 끝나고 이만큼 피할 틈이 있어요.
  static const double giantComboSlamSeconds = 0.7;
}

/// 적이 바깥 세상에 부탁하는 일들.
abstract class EnemyWorld {
  Vec get playerPos;
  Random get rng;

  /// 벽을 피해 움직여요. 벽에 막혔으면 true.
  bool moveEnemy(Enemy e, Vec delta);
  void dropWax(Vec pos);
  void summonRat(Vec pos);
  int get smallRatCount;

  /// 해골 파수꾼이 뼈를 던져요.
  void throwBone(Vec from, Vec dir);

  /// 나방이 등불 기름을 빨아가요. 남은 기름이 없으면 false.
  bool drainOil(double amount);

  /// 특성 '나방 분가루'가 있는지
  bool get mothsKeepAway;

  /// 촛농 거인이 내려쳐요(둘레에 큰 웅덩이, 가까우면 맞음).
  void waxSlam(Vec center);

  /// 촛농 거인이 촛농 덩이를 던져요(떨어진 곳에 작은 웅덩이).
  void throwGlob(Vec from, Vec dir);

  /// 촛농 거인이 돌진하다 벽에 부딪혀 촛농이 튀어요.
  void waxSplash(Vec at);
}

enum EnemyState { chase, windup, dash, crouch, charge, recover, drain }

class Enemy {
  final EnemyKind kind;
  Vec pos;
  double hp;
  EnemyState state = EnemyState.chase;
  double stateTimer = 0;
  Vec dashDir = Vec.zero;
  Vec knock = Vec.zero; // 밀려나는 속도
  double hurtFlash = 0; // 맞았을 때 깜빡임
  double slow = 1; // 1이면 보통 속도
  double _waxTimer = 0;
  double _summonTimer = 4;
  double dashCooldown;
  double _throwTimer = 1.6;
  double _strafeSign = 1;
  double _strafeTimer = 0;

  /// 해골이 물러나는 중인지(물러섬 자세로 그려요)
  bool retreating = false;

  /// 촛농 거인이 방금 내려쳤는지(recover 동안 내려친 자세로 그려요)
  bool justSlammed = false;

  /// 촛농 거인이 다음에 할 공격이 돌진인지(내려치기와 번갈아 해요)
  bool _nextIsCharge = false;

  /// 돌진 뒤에 이어지는 내려치기인지(신호가 0.7초로 짧아요)
  bool comboSlam = false;

  /// 체력이 절반 아래인지(촛농 거인이 더 빨라져요)
  bool get enraged => hp <= kind.hp / 2;

  Enemy(this.kind, this.pos)
      : hp = kind.hp,
        dashCooldown = 1.0;

  bool get isDead => hp <= 0;
  double get radius => kind.radius;
  double get speedPx => kind.tilesPerSecond * tileSize * slow;

  /// 보스가 돌진 직전 웅크린 상태인지(화면에 신호를 그려요).
  bool get isTelegraphing => state == EnemyState.crouch || state == EnemyState.windup;

  void hurt(double damage, Vec from, double knockbackPx) {
    hp -= damage;
    hurtFlash = 0.12;
    final push = (pos - from).normalized * (knockbackPx * 8);
    knock = kind.isBoss ? push * 0.25 : push;
  }

  void update(double dt, EnemyWorld world) {
    if (hurtFlash > 0) hurtFlash -= dt;
    if (knock.length > 1) {
      world.moveEnemy(this, knock * dt);
      knock = knock * pow(0.0005, dt).toDouble();
    } else {
      knock = Vec.zero;
    }
    stateTimer += dt;
    switch (kind) {
      case EnemyKind.sootRat:
        _ratThink(dt, world);
      case EnemyKind.waxBlob:
        _blobThink(dt, world);
      case EnemyKind.sootRatKing:
        _kingThink(dt, world);
      case EnemyKind.skeletonGuard:
        _skeletonThink(dt, world);
      case EnemyKind.shadowMoth:
        _mothThink(dt, world);
      case EnemyKind.waxGiant:
        _giantThink(dt, world);
    }
  }

  void _chase(double dt, EnemyWorld world, double speed) {
    final dir = (world.playerPos - pos).normalized;
    world.moveEnemy(this, dir * (speed * dt));
  }

  void _ratThink(double dt, EnemyWorld world) {
    dashCooldown -= dt;
    switch (state) {
      case EnemyState.chase:
        _chase(dt, world, speedPx);
        final close = pos.distanceTo(world.playerPos) < 3 * tileSize;
        if (close && dashCooldown <= 0) _enter(EnemyState.windup);
      case EnemyState.windup:
        if (stateTimer >= 0.3) {
          dashDir = (world.playerPos - pos).normalized;
          _enter(EnemyState.dash);
        }
      case EnemyState.dash:
        final blocked = world.moveEnemy(this, dashDir * (EnemyKind.ratDashTiles * tileSize * dt));
        if (blocked || stateTimer >= 0.35) {
          dashCooldown = 1.4 + world.rng.nextDouble() * 0.6;
          _enter(EnemyState.chase);
        }
      default:
        _enter(EnemyState.chase);
    }
  }

  void _blobThink(double dt, EnemyWorld world) {
    _chase(dt, world, speedPx);
    _waxTimer += dt;
    if (_waxTimer >= 0.7) {
      _waxTimer = 0;
      world.dropWax(pos);
    }
  }

  void _kingThink(double dt, EnemyWorld world) {
    _summonTimer -= dt;
    if (_summonTimer <= 0) {
      _summonTimer = 6;
      if (world.smallRatCount == 0) {
        world.summonRat(pos + const Vec(0, 18));
      }
    }
    switch (state) {
      case EnemyState.chase:
        _chase(dt, world, speedPx);
        if (stateTimer >= 2.5) _enter(EnemyState.crouch);
      case EnemyState.crouch:
        // 1.5초 동안 웅크려서 "곧 돌진해요" 신호를 줘요.
        if (stateTimer >= 1.5) {
          dashDir = (world.playerPos - pos).normalized;
          _enter(EnemyState.charge);
        }
      case EnemyState.charge:
        final blocked = world.moveEnemy(this, dashDir * (EnemyKind.kingChargeTiles * tileSize * dt));
        if (blocked || stateTimer >= 1.0) _enter(EnemyState.recover);
      case EnemyState.recover:
        if (stateTimer >= 1.0) _enter(EnemyState.chase);
      default:
        _enter(EnemyState.chase);
    }
  }

  void _skeletonThink(double dt, EnemyWorld world) {
    _throwTimer -= dt;
    final to = world.playerPos - pos;
    final dist = to.length;
    switch (state) {
      case EnemyState.chase:
        retreating = false;
        if (dist < EnemyKind.skeletonNearTiles * tileSize) {
          retreating = true;
          world.moveEnemy(this, to.normalized * (-speedPx * dt));
        } else if (dist > EnemyKind.skeletonFarTiles * tileSize) {
          world.moveEnemy(this, to.normalized * (speedPx * dt));
        } else {
          // 알맞은 거리에서는 옆으로 천천히 걸어요. 벽에 막히면 방향을 바꿔요.
          _strafeTimer -= dt;
          if (_strafeTimer <= 0) {
            _strafeTimer = 1.2 + world.rng.nextDouble();
            _strafeSign = world.rng.nextBool() ? 1 : -1;
          }
          final side = Vec(-to.y, to.x).normalized * (_strafeSign * speedPx * 0.6 * dt);
          if (world.moveEnemy(this, side)) _strafeSign = -_strafeSign;
        }
        if (_throwTimer <= 0 && dist < 7 * tileSize) _enter(EnemyState.windup);
      case EnemyState.windup:
        retreating = false;
        if (stateTimer >= 0.5) {
          world.throwBone(pos, (world.playerPos - pos).normalized);
          _throwTimer = 2.0 + world.rng.nextDouble() * 0.8;
          _enter(EnemyState.recover);
        }
      case EnemyState.recover:
        if (stateTimer >= 0.3) _enter(EnemyState.chase);
      default:
        _enter(EnemyState.chase);
    }
  }

  void _mothThink(double dt, EnemyWorld world) {
    final to = world.playerPos - pos;
    final dist = to.length;
    // 날갯짓으로 살짝 흔들리며 날아요.
    final wobble = Vec(-to.y, to.x).normalized * (sin(stateTimer * 5 + pos.x) * speedPx * 0.4 * dt);
    if (world.mothsKeepAway && dist < EnemyKind.mothAvoidTiles * tileSize) {
      _enter(EnemyState.chase);
      world.moveEnemy(this, to.normalized * (-speedPx * dt) + wobble);
      return;
    }
    final close = dist < EnemyKind.mothDrainTiles * tileSize;
    switch (state) {
      case EnemyState.drain:
        if (!close || !world.drainOil(EnemyKind.mothDrainPerSecond * dt)) {
          _enter(EnemyState.chase);
        } else if (dist > 0.7 * tileSize) {
          world.moveEnemy(this, to.normalized * (speedPx * 0.3 * dt));
        }
      default:
        if (dist > 0.8 * tileSize) world.moveEnemy(this, to.normalized * (speedPx * dt) + wobble);
        if (close && world.drainOil(0)) _enter(EnemyState.drain);
    }
  }

  void _giantThink(double dt, EnemyWorld world) {
    final speed = speedPx * (enraged ? 1.3 : 1.0);
    final rest = enraged ? 2.0 : 2.8;
    _waxTimer += dt;
    if (_waxTimer >= 1.0 && state == EnemyState.chase) {
      _waxTimer = 0;
      world.dropWax(pos + Vec(0, radius * 0.6));
    }
    switch (state) {
      case EnemyState.chase:
        justSlammed = false;
        _chase(dt, world, speed);
        if (stateTimer >= rest) {
          comboSlam = false;
          _enter(_nextIsCharge ? EnemyState.windup : EnemyState.crouch);
          _nextIsCharge = !_nextIsCharge;
        }
      case EnemyState.crouch:
        // 두 팔을 들어 "곧 내려쳐요" 신호를 줘요(혼자면 1.1초, 돌진 뒤 연계면 0.7초).
        if (stateTimer >= (comboSlam ? EnemyKind.giantComboSlamSeconds : 1.1)) {
          world.waxSlam(pos);
          final aim = (world.playerPos - pos).normalized;
          for (final a in const [-0.35, 0.0, 0.35]) {
            world.throwGlob(pos, Vec(aim.x * cos(a) - aim.y * sin(a), aim.x * sin(a) + aim.y * cos(a)));
          }
          justSlammed = true;
          _enter(EnemyState.recover);
        }
      case EnemyState.windup:
        // 0.9초 움츠려 "곧 돌진해요" 신호. 방향은 신호가 끝날 때 정해요.
        if (stateTimer >= 0.9) {
          dashDir = (world.playerPos - pos).normalized;
          _enter(EnemyState.charge);
        }
      case EnemyState.charge:
        final blocked = world.moveEnemy(this, dashDir * (EnemyKind.giantChargeTiles * tileSize * dt));
        if (blocked) {
          world.waxSplash(pos + dashDir * radius);
          _enter(EnemyState.dash); // 벽에 부딪혀 잠깐 휘청여요
        } else if (stateTimer >= 1.0) {
          comboSlam = true;
          _enter(EnemyState.crouch); // 달리기가 끝나면 바로 내려치기로 이어져요
        }
      case EnemyState.dash:
        if (stateTimer >= 0.4) {
          comboSlam = true;
          _enter(EnemyState.crouch);
        }
      case EnemyState.recover:
        if (stateTimer >= 0.8) _enter(EnemyState.chase);
      default:
        _enter(EnemyState.chase);
    }
  }

  void _enter(EnemyState s) {
    state = s;
    stateTimer = 0;
  }
}
