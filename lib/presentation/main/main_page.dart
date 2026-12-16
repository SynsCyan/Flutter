// presentation 계층: 메인 화면
//
// 홈 화면을 터치하면 오는 화면이에요. 버튼 5개로 다른 화면에 가요.
//   홈 → 홈 화면, 채팅 → 채팅 화면, 설정 → 설정 화면,
//   까마귀 상인 → 강화 화면, 게임 시작 → 게임 시작 화면
import 'package:material_ui/material_ui.dart';

import '../app_routes.dart';
import 'main_controller.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  late final MainController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MainController()..initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(String route) {
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Main'),
      ),
      body: Center(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            if (_controller.isLoading) {
              return const CircularProgressIndicator();
            }
            // 가로 화면이라 버튼을 한 줄로 늘어놓고, 넘치면 다음 줄로 내려요.
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  key: const Key('main_home_button'),
                  onPressed: () => AppRoutes.goHome(context),
                  icon: const Icon(Icons.home),
                  label: const Text('홈'),
                ),
                FilledButton.tonalIcon(
                  key: const Key('main_chat_button'),
                  onPressed: () => _open(AppRoutes.chat),
                  icon: const Icon(Icons.chat),
                  label: const Text('채팅'),
                ),
                FilledButton.tonalIcon(
                  key: const Key('main_setting_button'),
                  onPressed: () => _open(AppRoutes.setting),
                  icon: const Icon(Icons.settings),
                  label: const Text('설정'),
                ),
                FilledButton.tonalIcon(
                  key: const Key('main_raven_merchant_button'),
                  onPressed: () => _open(AppRoutes.ravenMerchant),
                  icon: const Icon(Icons.storefront),
                  label: const Text('까마귀 상인'),
                ),
                FilledButton.icon(
                  key: const Key('main_start_game_button'),
                  onPressed: () => _open(AppRoutes.startGame),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('게임 시작'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
