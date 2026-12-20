// presentation 계층: 메인 화면(로비)에서 누를 수 있는 곳 목록
//
// 잼민이 로비 HTML(wick_lobby_로비애니메이션)의 HOTSPOTS를 그대로 옮겼어요. 좌표는 그림(1280x720)을 1로 본 비율이에요.
// 한 번 누르면 고르고(살짝 튀어나와요), 고른 것을 한 번 더 누르면 동작해요.
// 12/20 시안님 결정: 이름표의 '로그'는 '도적', '키퍼'는 '수호자'로 불러요.
// 12/20 잼민이 새 로비: 떼어 낸 그림 6장의 자리(layer)를 더했어요. 누르는 자리(poly)는 그대로예요.
// 데모는 골든 리트리버로만 해서, 다른 캐릭터는 '곧 만나요'를 보여 줘요(12/20).
import 'dart:ui';

enum LobbyAction { comingSoon, retriever, ravenShop, enterCrypt }

class LobbyHotspot {
  const LobbyHotspot(
      {required this.id,
      required this.title,
      required this.action,
      required this.toast,
      required this.cyan,
      required this.kind,
      required this.anchor,
      required this.labelPos,
      required this.poly,
      required this.layer,
      required this.scaleTarget,
      required this.yTarget});
  final String id, title, action, toast;
  final bool cyan;
  final LobbyAction kind;
  final Offset anchor, labelPos; // 비율(0~1)
  final List<Offset> poly; // 비율(0~1), 누르는 자리
  /// 떼어 낸 그림(`assets/ui/lobby_layer_<id>.png`)을 놓을 왼쪽 위 자리(그림 좌표)
  final Offset layer;
  final double scaleTarget, yTarget;

  /// 그림 좌표(1280x720)로 바꾼 모양
  List<Offset> get pxPoly => [for (final p in poly) Offset(p.dx * lobbyW, p.dy * lobbyH)];

  Offset get pxAnchor => Offset(anchor.dx * lobbyW, anchor.dy * lobbyH);

  bool contains(Offset px) {
    final pts = pxPoly;
    var inside = false;
    for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
      final a = pts[i], b = pts[j];
      if ((a.dy > px.dy) != (b.dy > px.dy) && px.dx < (b.dx - a.dx) * (px.dy - a.dy) / (b.dy - a.dy + 1e-6) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }
}

const double lobbyW = 1280;
const double lobbyH = 720;

const List<LobbyHotspot> lobbyHotspots = [
  LobbyHotspot(
    id: 'fox',
    title: '붉은 여우 · 화염 마법사',
    action: '곧 만나요',
    toast: '붉은 여우는 다음 업데이트에서 만나요. 데모는 골든 리트리버로 해요.',
    cyan: false,
    kind: LobbyAction.comingSoon,
    anchor: Offset(0.244, 0.858),
    labelPos: Offset(0.242, 0.562),
    poly: [
      Offset(0.222, 0.585),
      Offset(0.240, 0.618),
      Offset(0.270, 0.610),
      Offset(0.292, 0.582),
      Offset(0.298, 0.640),
      Offset(0.304, 0.708),
      Offset(0.298, 0.775),
      Offset(0.304, 0.822),
      Offset(0.282, 0.858),
      Offset(0.258, 0.878),
      Offset(0.236, 0.865),
      Offset(0.214, 0.838),
      Offset(0.184, 0.818),
      Offset(0.168, 0.742),
      Offset(0.194, 0.722),
      Offset(0.205, 0.660),
      Offset(0.218, 0.615)
    ],
    layer: Offset(212, 416),
    scaleTarget: 1.13,
    yTarget: -10.0,
  ),
  LobbyHotspot(
    id: 'retriever',
    title: '골든 리트리버 · 등불 수호자',
    action: '[ 데모 캐릭터 ]',
    toast: '골든 리트리버가 등불을 들었어요. 가운데 문을 눌러 지하묘지로 가요.',
    cyan: false,
    kind: LobbyAction.retriever,
    anchor: Offset(0.384, 0.785),
    labelPos: Offset(0.384, 0.515),
    poly: [
      Offset(0.365, 0.538),
      Offset(0.408, 0.538),
      Offset(0.432, 0.578),
      Offset(0.434, 0.648),
      Offset(0.428, 0.708),
      Offset(0.422, 0.778),
      Offset(0.398, 0.798),
      Offset(0.368, 0.795),
      Offset(0.342, 0.775),
      Offset(0.320, 0.752),
      Offset(0.322, 0.695),
      Offset(0.340, 0.630),
      Offset(0.342, 0.580)
    ],
    layer: Offset(408, 383),
    scaleTarget: 1.13,
    yTarget: -10.0,
  ),
  LobbyHotspot(
    id: 'cat',
    title: '샴 고양이 · 그림자 도적',
    action: '곧 만나요',
    toast: '샴 고양이는 다음 업데이트에서 만나요. 데모는 골든 리트리버로 해요.',
    cyan: false,
    kind: LobbyAction.comingSoon,
    anchor: Offset(0.616, 0.785),
    labelPos: Offset(0.616, 0.515),
    poly: [
      Offset(0.578, 0.536),
      Offset(0.598, 0.562),
      Offset(0.625, 0.562),
      Offset(0.644, 0.536),
      Offset(0.654, 0.592),
      Offset(0.658, 0.650),
      Offset(0.668, 0.700),
      Offset(0.658, 0.762),
      Offset(0.634, 0.795),
      Offset(0.598, 0.798),
      Offset(0.575, 0.775),
      Offset(0.568, 0.715),
      Offset(0.570, 0.650),
      Offset(0.572, 0.595)
    ],
    layer: Offset(721, 378),
    scaleTarget: 1.13,
    yTarget: -10.0,
  ),
  LobbyHotspot(
    id: 'bear',
    title: '반달곰 · 수호 기사',
    action: '곧 만나요',
    toast: '반달곰은 다음 업데이트에서 만나요. 데모는 골든 리트리버로 해요.',
    cyan: false,
    kind: LobbyAction.comingSoon,
    anchor: Offset(0.742, 0.860),
    labelPos: Offset(0.742, 0.588),
    poly: [
      Offset(0.715, 0.608),
      Offset(0.760, 0.612),
      Offset(0.788, 0.642),
      Offset(0.796, 0.708),
      Offset(0.802, 0.792),
      Offset(0.804, 0.840),
      Offset(0.768, 0.875),
      Offset(0.728, 0.878),
      Offset(0.674, 0.858),
      Offset(0.670, 0.805),
      Offset(0.692, 0.742),
      Offset(0.692, 0.668),
      Offset(0.702, 0.628)
    ],
    layer: Offset(861, 431),
    scaleTarget: 1.13,
    yTarget: -10.0,
  ),
  LobbyHotspot(
    id: 'raven',
    title: '까마귀 상인 · 영혼 구슬 강화',
    action: '[ 한 번 더 누르면 열려요 ]',
    toast: '',
    cyan: true,
    kind: LobbyAction.ravenShop,
    anchor: Offset(0.846, 0.668),
    labelPos: Offset(0.842, 0.398),
    poly: [
      Offset(0.852, 0.418),
      Offset(0.896, 0.422),
      Offset(0.916, 0.468),
      Offset(0.928, 0.545),
      Offset(0.930, 0.620),
      Offset(0.896, 0.658),
      Offset(0.880, 0.690),
      Offset(0.820, 0.686),
      Offset(0.755, 0.650),
      Offset(0.752, 0.585),
      Offset(0.768, 0.515),
      Offset(0.822, 0.505),
      Offset(0.830, 0.465)
    ],
    layer: Offset(954, 295),
    scaleTarget: 1.10,
    yTarget: -8.0,
  ),
  LobbyHotspot(
    id: 'gate',
    title: '지하묘지 입구',
    action: '[ 한 번 더 누르면 입장 ]',
    toast: '철문이 삐걱 열려요...',
    cyan: false,
    kind: LobbyAction.enterCrypt,
    anchor: Offset(0.500, 0.545),
    labelPos: Offset(0.500, 0.130),
    poly: [
      Offset(0.500, 0.138),
      Offset(0.558, 0.155),
      Offset(0.604, 0.215),
      Offset(0.626, 0.295),
      Offset(0.645, 0.305),
      Offset(0.646, 0.465),
      Offset(0.602, 0.548),
      Offset(0.580, 0.562),
      Offset(0.420, 0.562),
      Offset(0.398, 0.548),
      Offset(0.354, 0.465),
      Offset(0.355, 0.305),
      Offset(0.374, 0.295),
      Offset(0.396, 0.215),
      Offset(0.442, 0.155)
    ],
    layer: Offset(468, 88),
    scaleTarget: 1.075,
    yTarget: -7.0,
  ),
];
