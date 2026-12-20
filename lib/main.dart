// 앱의 시작점: 앱을 켜면 인트로 화면부터 보여 줘요.
// 화면끼리 오가는 길(동선)은 presentation/app_routes.dart에 모아 뒀어요.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'presentation/app_routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 게임은 가로 화면이라서, 안드로이드 앱에서는 가로로 고정해요. (웹에서는 영향 없음)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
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
