import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/audio/sound_player.dart';
import 'package:hello_world/application/setting/setting_service.dart';
import 'package:hello_world/domain/audio/sound.dart';
import 'package:hello_world/domain/setting/setting_model.dart';
import 'package:hello_world/domain/setting/setting_store.dart';

void main() {
  test('저장해 둔 설정을 읽으면 소리 재생기에 바로 적용돼요', () async {
    final player = SilentSoundPlayer();
    Sounds.current = player;
    final store = MemorySettingStore(const SettingModel(soundOn: false, musicVolume: 0.2, sfxVolume: 0.4));
    final service = SettingService(store: store);
    await service.load();
    expect(player.muted, isTrue);
    expect(player.musicVolume, 0.2);
    expect(player.sfxVolume, 0.4);
    player.play(Sfx.uiClick);
    expect(player.played, isEmpty, reason: '소리를 끄면 효과음도 안 나요');
  });

  test('바꾸면 저장하고, 같은 값이면 다시 저장하지 않아요. 볼륨은 0~1로 잘라요', () async {
    Sounds.current = SilentSoundPlayer();
    final store = MemorySettingStore();
    final service = SettingService(store: store);
    service.setMusicVolume(1.7);
    expect(service.value.musicVolume, 1);
    service.setMusicVolume(1);
    expect(store.saves, 1);
    service.setSfxVolume(-3);
    expect(service.value.sfxVolume, 0);
    service.toggleAmbience();
    expect(store.value.ambience, isFalse);
    expect(SettingModel.percent(0.555), '56%');
  });
}
