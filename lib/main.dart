// 앱의 시작점: 앱을 켜면 인트로 화면부터 보여 줘요.
// 화면끼리 오가는 길(동선)은 presentation/app_routes.dart에 모아 뒀어요.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'application/audio/sound_player.dart';
import 'application/setting/setting_service.dart';
import 'infrastructure/audio/flame_sound_player.dart';
import 'infrastructure/setting/prefs_setting_store.dart';
import 'presentation/app_routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 게임은 가로 화면이라서, 안드로이드 앱에서는 가로로 고정해요. (웹에서는 영향 없음)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  // 소리(12/21): 진짜 재생기를 끼우고 파일을 미리 읽어 둬요. 테스트에서는 소리 없는 재생기가 그대로 쓰여요.
  final sound = FlameSoundPlayer();
  Sounds.current = sound;
  sound.preload();
  // 환경 설정(12/23): 저장해 둔 소리·볼륨·연출 설정을 읽어서 바로 적용해요.
  SettingService.current = SettingService(store: PrefsSettingStore())..load();
  runApp(const WickApp());
}

class WickApp extends StatelessWidget {
  const WickApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WICK : The Lightkeeper',
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.intro,
      routes: AppRoutes.table,
    );
  }
}
