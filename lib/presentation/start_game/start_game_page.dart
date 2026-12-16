// presentation 계층: 게임 시작 화면
//
// 지금은 진짜 게임 대신 [성공] 버튼만 있어요.
// [성공]을 누르면 다른 화면을 모두 닫고 홈 화면으로 돌아가요.
import 'package:material_ui/material_ui.dart';

import '../app_routes.dart';
import 'start_game_controller.dart';

class StartGamePage extends StatefulWidget {
  const StartGamePage({super.key});

  @override
  State<StartGamePage> createState() => _StartGamePageState();
}

class _StartGamePageState extends State<StartGamePage> {
  late final StartGameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StartGameController()..initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('StartGame'),
      ),
      body: Center(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            if (_controller.isLoading) {
              return const CircularProgressIndicator();
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('게임 진행 중... (진짜 게임은 다음 단계에서 만들어요)'),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('start_game_success_button'),
                  onPressed: () => AppRoutes.goHome(context),
                  child: const Text('[성공]'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
