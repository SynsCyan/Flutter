// presentation 계층: 메인 화면(로비)에서 누를 수 있는 것들
//
// 12/20 밤 잼민이 최종 로비(wick_lobby_최종_레이어.html)의 자리·이름·설명을 그대로 옮겼어요.
// 좌표는 모두 1280x720 그림 기준이에요.
import 'dart:math' as math;
import 'dart:ui';

import '../../domain/game/character.dart';

const double lobbyW = 1280;
const double lobbyH = 720;

/// 로비에 서 있는 캐릭터 4명과 까마귀 상인
class LobbySprite {
  const LobbySprite({
    required this.id,
    required this.label,
    required this.role,
    required this.en,
    required this.desc,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.cx,
    required this.botY,
    this.cyan = false,
  });

  final String id, label, role, en, desc;

  /// 그림 왼쪽 위 자리와 크기
  final double x, y, w, h;

  /// 커질 때 기준이 되는 발밑 가운데
  final double cx, botY;

  /// 까마귀 상인만 청록색
  final bool cyan;

  bool get isHero => id != 'raven';

  /// 12/22: 네 캐릭터 모두 고를 수 있어요(시안님 "나머지 캐릭터 작업").
  bool get playable => character != null;

  /// 이 그림이 어떤 캐릭터인지(까마귀는 null)
  Character? get character => switch (id) {
        'retriever' => Character.retriever,
        'fox' => Character.fox,
        'cat' => Character.cat,
        'bear' => Character.bear,
        _ => null,
      };

  Rect get rect => Rect.fromLTWH(x, y, w, h);
}

/// 그리는 순서(뒤 → 앞). 누를 때는 거꾸로(앞에 있는 것부터) 봐요.
const List<LobbySprite> lobbySprites = [
  LobbySprite(
    id: 'retriever',
    label: '루멘',
    role: '등불 수호자',
    en: 'Lumen · Lantern Guardian (골든 리트리버)',
    desc: '흔들리지 않는 신념과 따뜻한 결의로 동료들의 곁을 지키는 든든한 수호자입니다.',
    x: 391,
    y: 368,
    w: 182,
    h: 218,
    cx: 482,
    botY: 586,
  ),
  LobbySprite(
    id: 'cat',
    label: '실크',
    role: '그림자 도적',
    en: 'Silk · Shadow Rogue (샴고양이)',
    desc: '차가운 시선과 은신술로 어둠 속 적의 빈틈을 노리는 재빠른 추적자입니다.',
    x: 701,
    y: 375,
    w: 186,
    h: 213,
    cx: 794,
    botY: 588,
  ),
  LobbySprite(
    id: 'raven',
    label: '오닉스',
    role: '까마귀 상인',
    en: 'Onyx · Raven Merchant',
    desc: '신비한 영혼 구슬과 두루마리를 거래하는 야영지의 상인입니다. 모험 전 유물을 정비하세요.',
    x: 934,
    y: 282,
    w: 269,
    h: 234,
    cx: 1068,
    botY: 516,
    cyan: true,
  ),
  LobbySprite(
    id: 'fox',
    label: '엠버',
    role: '화염 마법사',
    en: 'Ember · Fire Mage (붉은 여우)',
    desc: '등불과 고대 주문을 다루는 불꽃의 인도자입니다. 어둠 속에서도 마법 불씨로 길을 밝힙니다.',
    x: 194,
    y: 413,
    w: 188,
    h: 229,
    cx: 288,
    botY: 642,
  ),
  LobbySprite(
    id: 'bear',
    label: '베른',
    role: '수호 기사',
    en: 'Bern · Guardian Knight (흑곰)',
    desc: '붉은 망토와 강철 어깨 갑옷을 두른 최전방의 기사입니다. 거대한 위협 앞에서도 물러서지 않습니다.',
    x: 840,
    y: 415,
    w: 224,
    h: 229,
    cx: 952,
    botY: 644,
  ),
];

LobbySprite lobbySprite(String id) => lobbySprites.firstWhere((s) => s.id == id);

/// 가운데 묘지 철문(아치 안쪽 자리)
class LobbyGate {
  static const double left = 533, right = 747, mid = 640, springY = 252, peakY = 146, botY = 416;
  static const String label = '묘지 문', role = '던전 입구', en = 'Cemetery Gate';
  static const String desc = '어둠이 깃든 묘지로 향하는 철문입니다. 한 번 더 누르면 문이 활짝 열리며 탐험을 시작합니다.';
  static const double rx = (right - left) / 2, ry = springY - peakY;

  /// 누르기 좋은 가운데 점
  static const Offset center = Offset(mid, 330);

  static bool contains(Offset p) {
    if (p.dx < left || p.dx > right || p.dy < peakY || p.dy > botY) return false;
    if (p.dy >= springY) return true;
    final dx = (p.dx - mid) / rx, dy = (p.dy - springY) / ry;
    return dx * dx + dy * dy <= 1.04;
  }

  static Path archPath() => Path()
    ..moveTo(left, botY)
    ..lineTo(left, springY)
    ..arcTo(Rect.fromCenter(center: const Offset(mid, springY), width: rx * 2, height: ry * 2), math.pi, math.pi, false)
    ..lineTo(right, botY)
    ..close();
}

/// 모닥불(누르면 불티가 날려요)
class LobbyFire {
  static const Offset center = Offset(640, 562);
  static const double rx = 74, ry = 88;
  static bool contains(Offset p) {
    final dx = (p.dx - center.dx) / rx, dy = (p.dy - center.dy) / ry;
    return dx * dx + dy * dy <= 1;
  }
}

// 화면 위 버튼(그림 좌표). HTML처럼 왼쪽 위 집, 오른쪽 위 [영혼 구슬 칸][소리][설정].
const Rect lobbyHomeButton = Rect.fromLTWH(12, 12, 44, 44);
const Rect lobbySettingButton = Rect.fromLTWH(1280 - 12 - 44, 12, 44, 44);
const Rect lobbySoundButton = Rect.fromLTWH(1280 - 12 - 44 - 6 - 44, 12, 44, 44);
const Rect lobbySoulBadge = Rect.fromLTWH(1280 - 12 - 44 - 6 - 44 - 6 - 96, 13, 96, 42);
