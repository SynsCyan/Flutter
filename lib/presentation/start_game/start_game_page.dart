// presentation 계층: 게임 시작 화면
//
// [성공]을 누르면 1층 첫 방(무기방)에서 게임이 시작돼요.
// (게임 화면이 이 화면을 대신해서, 뒤로 가기를 눌러도 여기로 돌아오지 않아요.)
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
                const Text('1층으로 내려갈 준비가 됐어요'),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('start_game_success_button'),
                  onPressed: () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.game),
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
