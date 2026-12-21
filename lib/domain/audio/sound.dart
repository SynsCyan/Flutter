// domain 계층: 게임에서 나는 소리 목록(12/21 시안님 "소리파일부터").
// 어떤 일이 일어나면 어떤 소리를 낼지만 정해요. 실제로 소리를 트는 건 infrastructure 계층이에요.
// 소리 파일은 tool/audio/make_sfx.py로 만들어 assets/audio/에 있어요.

/// 한 번 나는 효과음.
enum Sfx {
  // 인트로·로비(잼민이 인트로 HTML 소리를 그대로 옮김)
  uiClick('ui_click'),
  ignite('ignite'),
  revealSwell('reveal_swell'),
  gate('gate'),
  // 게임
  swing('swing'),
  swingHeavy('swing_heavy'),
  hit('hit'),
  enemyDie('enemy_die'),
  playerHurt('player_hurt'),
  dodge('dodge'),
  pickup('pickup'),
  oilPickup('oil_pickup'),
  lanternThrow('lantern_throw'),
  fireHit('fire_hit'),
  doorsOpen('doors_open'),
  stairsOpen('stairs_open'),
  altarChime('altar_chime'),
  bossRoar('boss_roar'),
  fearTick('fear_tick');

  final String file;
  const Sfx(this.file);
  String get path => '$file.mp3';
}

/// 계속 반복되는 배경 소리.
enum Bgm {
  wind('wind_loop'), // 인트로·로비 밤바람
  dungeon('bgm_dungeon'),
  boss('bgm_boss');

  final String file;
  const Bgm(this.file);
  String get path => '$file.mp3';
}
