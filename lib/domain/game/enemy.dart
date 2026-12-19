// domain 계층: 적과 1층 보스의 움직임 규칙
//
// - 그을음 쥐: 체력 1, 다가오다가 가까우면 잠깐 멈췄다가 빠르게 돌진해요.
// - 촛농 덩어리: 체력 3, 느리게 따라오고 지나간 자리에 촛농을 남겨요(밟으면 느려짐).
// - 그을음 쥐 왕(1층 보스): 체력 12. 1.5초 웅크려 신호를 준 뒤 크게 돌진하고,
//   작은 쥐가 없으면 1마리를 불러요. 튜토리얼보다 조금 어려운 정도예요.
//
// 적은 "어디로 움직이고 싶은지"만 정하고, 벽에 부딪히는 처리는 EnemyWorld가 해요.
import 'dart:math';

import 'geometry.dart';
import 'tuning.dart';

enum EnemyKind {
  // 첫 테스트 후기(12/19): 몹 이동속도를 낮췄어요(쥐 2.4→1.8, 촛농 1.0→0.8, 쥐 왕 1.3→1.05).
  sootRat('그을음 쥐', hp: 1, radius: 5, tilesPerSecond: 1.8),
  waxBlob('촛농 덩어리', hp: 3, radius: 6, tilesPerSecond: 0.8),
  sootRatKing('그을음 쥐 왕', hp: 12, radius: 12, tilesPerSecond: 1.05);

  /// 돌진 속도(칸/초). 쥐 7→5.5, 쥐 왕 8→6.5.
  static const double ratDashTiles = 5.5;
  static const double kingChargeTiles = 6.5;

  final String koreanName;
  final double hp;
  final double radius; // 픽셀
  final double tilesPerSecond;

  const EnemyKind(this.koreanName,
      {required this.hp, required this.radius, required this.tilesPerSecond});

  bool get isBoss => this == EnemyKind.sootRatKing;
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
}

enum EnemyState { chase, windup, dash, crouch, charge, recover }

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

  Enemy(this.kind, this.pos)
      : hp = kind.hp,
        dashCooldown = 1.0;

  bool get isDead => hp <= 0;
  double get radius => kind.radius;
  double get speedPx => kind.tilesPerSecond * tileSize * slow;

  /// 보스가 돌진 직전 웅크린 상태인지(화면에 신호를 그려요).
  bool get isTelegraphing =>
      state == EnemyState.crouch || state == EnemyState.windup;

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

  void _enter(EnemyState s) {
    state = s;
    stateTimer = 0;
  }
}
