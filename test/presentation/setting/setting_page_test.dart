import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/application/audio/sound_player.dart';
import 'package:hello_world/application/setting/setting_service.dart';
import 'package:hello_world/domain/setting/setting_store.dart';
import 'package:hello_world/presentation/setting/setting_page.dart';
import 'package:hello_world/presentation/setting/settings_panel.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late MemorySettingStore store;
  setUp(() {
    Sounds.current = SilentSoundPlayer();
    store = MemorySettingStore();
    SettingService.current = SettingService(store: store);
  });

  Finder tapTarget(String key) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(GestureDetector)).first;

  testWidgets('설정 창: 소리·연출 켜고 끄기, 볼륨 막대를 끌면 퍼센트가 바뀌고 저장돼요', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingPage()));
    await tester.pump();
    expect(find.text('환경 설정'), findsOneWidget);
    expect(find.text('55%'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);

    await tester.tap(tapTarget('settings_sound'));
    await tester.pump();
    expect(Sounds.current.muted, isTrue);

    await tester.tap(tapTarget('settings_ambience'));
    await tester.pump();
    expect(SettingService.current.value.ambience, isFalse);

    // 배경음 막대 맨 왼쪽을 누르면 0%
    final bar = tapTarget('settings_music');
    await tester.tapAt(tester.getTopLeft(bar) + const Offset(1, 10));
    await tester.pump();
    expect(find.text('0%'), findsOneWidget);
    expect(Sounds.current.musicVolume, 0);

    // 효과음 막대를 오른쪽 끝까지 끌면 100%
    final sfx = tapTarget('settings_sfx');
    await tester.dragFrom(tester.getCenter(sfx), const Offset(400, 0));
    await tester.pump();
    expect(find.text('100%'), findsOneWidget);
    expect(Sounds.current.sfxVolume, 1);
    expect(store.value.sfxVolume, 1);
    expect(store.value.soundOn, isFalse);
  });

  testWidgets('작은 휴대폰 배율에서도 넘치지 않아요', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SettingsPanel(ui: 0.7, onClose: () {})))));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
