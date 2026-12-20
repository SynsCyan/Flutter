// infrastructure 계층: 도트 그림(스프라이트) 불러오기
//
// 시안님이 제미나이로 그린 시트를 tool/art/slice.py로 잘라 16픽셀 기준으로 줄인 그림이
// assets/sprites/ 에 있어요. 게임을 켤 때 한 번만 읽어 두고, 화면 그리기(presentation)에서 꺼내 써요.
// 그림을 아직 못 읽었으면(테스트 중이거나 불러오는 중) 그리는 쪽이 예전 색 블록으로 대신 그려요.
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

class WickSprites {
  WickSprites._(this._images);

  final Map<String, ui.Image> _images;

  /// 다 읽은 그림 모음. 아직이면 null이에요.
  static WickSprites? current;
  static Future<WickSprites>? _loading;

  static final List<String> names = [
    // 바닥·벽·문
    'floor_0', 'floor_1', 'floor_cracked', 'floor_rubble', 'floor_moss',
    // 벽·문·벽 장식은 12/20 새 시트(tool/art/slice_walls_doors.py)예요.
    'wall_face', 'wall_face_b', 'wall_face_moss', 'wall_face_crack',
    'wall_bottom', 'wall_bottom_moss', 'wall_west', 'wall_west_moss', 'wall_east', 'wall_east_moss',
    'wall_bricks', 'wall_bricks_crack',
    'door_up_closed', 'door_up_open', 'door_left_closed', 'door_left_open',
    'door_right_closed', 'door_right_open', 'stairs',
    'deco_torch_lit', 'deco_torch_off', 'deco_candle_niche', 'deco_chain',
    'deco_cobweb', 'deco_roots', 'deco_banner', 'deco_skull_niche',
    // 묘지 소품·방 물건
    'grave_0', 'grave_1', 'grave_2', 'candles', 'bones',
    'pedestal_off', 'pedestal_on', 'chest', 'chest_open', 'altar_off', 'altar_on',
    'spring', 'spring_dry', 'crumble', 'crumble_cracking', 'pit', 'spike_down', 'spike_up',
    // 영혼 불꽃(체력)
    'flame_lit', 'flame_lit2', 'flame_shield', 'flame_empty',
    // 리트리버
    'hero_down_0', 'hero_down_1', 'hero_up_0', 'hero_up_1', 'hero_left_0', 'hero_right_0',
    'hero_left_1', 'hero_right_1', 'hero_pickup', // 옆걸음 둘째 칸·아이템 드는 포즈(12/19, tool/art/extra_frames.py)
    'hero_dash_left', 'hero_dash_right', 'hero_hurt',
    'hero_attack_down', 'hero_attack_up', 'hero_attack_left', 'hero_attack_right',
    // 적
    for (final who in ['rat', 'ratking'])
      for (final d in ['down', 'up', 'left', 'right'])
        for (final f in ['0', '1']) '${who}_${d}_$f',
    'blob_0', 'blob_1', 'blob_squash',
    // 올빼미 상인
    'owl_idle', 'owl_blink',
  ];

  /// 그림을 읽어요. 여러 번 불러도 한 번만 읽어요.
  static Future<WickSprites> load() => _loading ??= _load();

  static Future<WickSprites> _load() async {
    final map = <String, ui.Image>{};
    for (final n in names) {
      try {
        final data = await rootBundle.load('assets/sprites/$n.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        map[n] = (await codec.getNextFrame()).image;
      } catch (_) {
        // 그림 하나가 없어도 게임은 돌아가요(그 자리는 색 블록으로 그려요).
      }
    }
    return current = WickSprites._(map);
  }

  ui.Image? operator [](String name) => _images[name];

  int get count => _images.length;
}
