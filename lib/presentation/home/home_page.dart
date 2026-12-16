// presentation 계층: 홈 화면
//
// 인트로가 끝나고 START를 누르면 오는 화면이에요.
// 화면 아무 곳이나 터치하면 메인 화면으로 가요.
import 'package:material_ui/material_ui.dart';

import '../app_routes.dart';
import 'home_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HomeController()..initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goMain() {
    Navigator.of(context).pushNamed(AppRoutes.main);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 홈은 첫 화면이라 뒤로 가기 화살표를 숨겨요.
      appBar: AppBar(
        title: const Text('Home'),
        automaticallyImplyLeading: false,
      ),
      // behavior: opaque → 글자가 없는 빈 곳을 눌러도 터치로 쳐 줘요.
      body: GestureDetector(
        key: const Key('home_touch_area'),
        behavior: HitTestBehavior.opaque,
        onTap: _goMain,
        child: SizedBox.expand(
          child: Center(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                if (_controller.isLoading) {
                  return const CircularProgressIndicator();
                }
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _controller.state.title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text('화면을 아무 곳이나 터치하세요'),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
