// domain 계층: 게임에서 나는 소리 목록(12/21 시안님 "소리파일부터").
// 어떤 일이 일어나면 어떤 소리를 낼지만 정해요. 실제로 소리를 트는 건 infrastructure 계층이에요.
// 12/22: 효과음은 Kenney CC0 묶음, 배경음은 시안님이 Suno로 만든 곡이에요(assets/audio/CREDITS.md).
// 파일은 tool/audio/import_audio.py로 다듬어 assets/audio/에 이름_번호.mp3로 넣어요.
// 파일이 여러 개인 소리는 틀 때마다 그중 하나를 무작위로 골라요.

/// 한 번 나는 효과음.
enum Sfx {
  uiClick('ui_click', 2),
  ignite('ignite', 1),
  gate('gate', 1),
  swing('swing', 2),
  swingHeavy('swing_heavy', 1),
  hit('hit', 5),
  enemyDie('enemy_die', 3),
  playerHurt('player_hurt', 3),
  dodge('dodge', 4),
  pickup('pickup', 2),
  oilPickup('oil_pickup', 3),
  lanternThrow('lantern_throw', 4),
  fireHit('fire_hit', 3),
  doorsOpen('doors_open', 2),
  stairsOpen('stairs_open', 1),
  altarChime('altar_chime', 2),
  bossRoar('boss_roar', 1),
  fearTick('fear_tick', 1);

  const Sfx(this.file, this.variants);
  final String file;
  final int variants;

  /// assets/audio/ 안의 파일 이름들.
  List<String> get paths => [for (var i = 0; i < variants; i++) '${file}_$i.mp3'];
}

/// 계속 반복되는 배경음. 장면에 들어갈 때마다 그 장면 곡 중 하나를 무작위로 틀어요.
enum Bgm {
  title('bgm_title', 2), // 오프닝: lullaby
  lobby('bgm_lobby', 2), // 로비: campfire
  dungeon('bgm_dungeon', 4), // 던전: deep 4곡
  boss('bgm_boss', 2), // 보스방: iron anvil
  shop('bgm_shop', 1), // 올빼미 상점: candlelit crypt curiosities
  treasure('bgm_treasure', 1); // 보물방: the vault's whisper

  const Bgm(this.file, this.variants);
  final String file;
  final int variants;

  List<String> get paths => [for (var i = 0; i < variants; i++) '${file}_$i.mp3'];
}
