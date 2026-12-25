// infrastructure 계층: 도트 그림(스프라이트) 불러오기
//
// 시안님이 제미나이로 그린 시트를 tool/art/slice.py로 잘라 16픽셀 기준으로 줄인 그림이
// assets/sprites/ 에 있어요. 게임을 켤 때 한 번만 읽어 두고, 화면 그리기(presentation)에서 꺼내 써요.
// 그림을 아직 못 읽었으면(테스트 중이거나 불러오는 중) 그리는 쪽이 예전 색 블록으로 대신 그려요.
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

import 'layer_data.dart';

class WickSprites {
  WickSprites._(this._images);

  final Map<String, ui.Image> _images;

  /// 다 읽은 그림 모음. 아직이면 null이에요.
  static WickSprites? current;
  static Future<WickSprites>? _loading;

  static final List<String> names = [
    // 바닥·벽·문
    'floor_0', 'floor_1', 'floor_cracked', 'floor_rubble', 'floor_moss',
    // 방 테두리·문·위쪽 벽 장식은 잼민이 통합 목업을 자른 그림이에요(12/20, tool/art/slice_frame.py).
    'wall_bricks', 'stairs',
    'frame_top_rim', 'frame_top_face', 'frame_bottom_rim', 'frame_bottom_face',
    'frame_left_outer', 'frame_left_inner', 'frame_right_outer', 'frame_right_inner',
    for (final d in ['up', 'down', 'left', 'right'])
      for (final st in ['closed', 'open']) 'door_${d}_$st',
    'wall_torch', 'wall_banner', 'wall_chain', 'wall_candle_niche', 'wall_skull_niche', 'wall_cobweb', 'wall_cobweb_r',
    'wall_cobweb_bl', 'wall_cobweb_br',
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
    // 12/22 잼민이 새 캐릭터 자세 시트(맨손, 무기는 따로 겹쳐요). tool/art/char_layers.py
    for (final who in layerChars)
      for (final pose in layerPoses) 'layer_${who}_$pose',
    for (final w in [
      'sword', 'dagger', 'whip', 'hammer', 'greatsword', 'axe', 'bow', 'scythe', 'spear', 'staff', 'lantern', 'torch',
      'arrow', //
    ])
      'wpn_$w',
    // 적
    for (final who in ['rat', 'ratking'])
      for (final d in ['down', 'up', 'left', 'right'])
        for (final f in ['0', '1']) '${who}_${d}_$f',
    'blob_0', 'blob_1', 'blob_squash',
    // 올빼미 상인
    'owl_idle', 'owl_blink',
    // 유물 아이콘 13종, 미니맵 특수방 아이콘 5종(12/20, tool/art/hud_parts.py)
    for (final r in [
      'thickWick', 'bigOilCan', 'pilgrimHeart', 'glassShade', 'lightBoots', 'ashPouch', //
      // 12/20 밤 잼민이 유물 아이콘 v2로 바꿨어요(앞으로 쓸 유물 그림도 함께, tool/art/art_batch2.py).
      'emberPouch', 'whetstone', 'dagger', 'skullCoin', 'flameCage', 'redWick', 'spiritLantern',
    ])
      'relic_$r',
    for (final m in ['treasure', 'owlShop', 'boss', 'trap', 'fog']) 'mm_$m',
    // HUD 판 테두리·기름 막대 틀(잼민이 HUD 프레임)
    'hud_panel', 'hud_oil_frame', 'hud_box', 'frame_corner', 'door_stairs', 'door_stairs_closed', 'door_stairs_opening',
    // 12/20 밤 잼민이 두 번째 묶음(tool/art/art_batch2.py)
    // 양손검 루멘
    for (final d in ['down', 'up', 'left', 'right']) ...['hero2h_${d}_0', 'hero2h_${d}_1', 'hero2h_attack_$d'],
    // 드롭템·무기 아이콘·촛농 웅덩이
    'drop_oil', 'drop_ash', 'weapon_one', 'weapon_two', 'wax_0', 'wax_1',
    // 전투 효과·베기 궤적
    for (final i in ['0', '1', '2']) ...['fx_bolt_$i', 'fx_hit_$i', 'fx_smoke_$i', 'fx_slash1_$i', 'fx_slash2_$i'],
    // 올빼미 상점방·보물방 장식
    for (final n in [
      'shelf',
      'barrels',
      'crates',
      'sack',
      'table',
      'candles',
      'books',
      'sign',
      'rug',
      'cage',
      'scale',
      'papers'
    ])
      'decor_owl_$n',
    for (final n in [
      'coins',
      'coins_small',
      'brazier',
      'pillar',
      'statue',
      'vases',
      'jar',
      'banner',
      'rug',
      'skull',
      'chests',
      'chain'
    ])
      'decor_tr_$n',
    // 빈 시작 방 장식, 보스 체력 막대, 층 안내 판(잼민이 12/24, tool/art/art_1224.py)
    for (var i = 0; i <= 5; i++) 'decor_st_seal_$i',
    for (final n in ['lamp', 'bench', 'candles', 'rug', 'ruin_tl', 'ruin_tr', 'ruin_bl', 'ruin_br']) 'decor_st_$n',
    for (final n in ['frame', 'fill', 'fill_teal', 'lost', 'plate', 'skull', 'skull_crown']) 'ui_boss_$n',
    'ui_floor_banner',
    'ui_floor_banner_frost',
    // 2층 적·보스·박쥐 화부(잼민이 12/24, tool/art/art_1224b.py)
    for (final d in ['down', 'up', 'left', 'right'])
      for (final p in ['walk0', 'walk1', 'windup', 'throw', 'hurt', 'back']) 'skel_${d}_$p',
    for (var i = 0; i < 4; i++) 'bone_$i',
    for (var i = 0; i < 3; i++) 'bonebreak_$i',
    for (var i = 0; i < 4; i++) ...['moth_fly_$i', 'moth_drain_$i'],
    'moth_hurt', 'moth_burn_0', 'moth_burn_1', 'moth_burn_2',
    for (var i = 0; i < 3; i++) 'oildrop_$i',
    for (final d in ['down', 'up', 'left', 'right'])
      for (final p in ['walk0', 'walk1', 'raise', 'slam', 'hurt', 'crouch', 'run0', 'run1', 'dazed']) 'giant_${d}_$p',
    for (var i = 0; i < 5; i++) 'giant_die_$i',
    for (var i = 0; i < 4; i++) ...['giantpuddle_$i', 'glob_$i'],
    'bat_idle_0', 'bat_idle_1', 'bat_talk', 'bat_nod',
    for (var i = 0; i < 4; i++) 'bat_ex_$i',
    'bat_brazier', 'bat_rubble',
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
