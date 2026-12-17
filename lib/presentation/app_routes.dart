// presentation 계층: 화면 이동(동선) 지도
//
// 화면마다 "주소(이름)"를 붙여 두고, 버튼을 누르면 그 주소로 이동해요.
// 예) Navigator.pushNamed(context, AppRoutes.chat) → 채팅 화면이 열려요.
//
// 동선:
//   인트로 --START--> 홈 --아무 곳이나 터치--> 메인
//   메인 --> 홈 / 채팅 / 설정 / 까마귀 상인 / 게임 시작
//   게임 시작 --[성공]--> 1층 게임(무기방) --계단--> 클리어 창 --> 홈
import 'package:material_ui/material_ui.dart';

import 'chat/chat_page.dart';
import 'game/game_page.dart';
import 'home/home_page.dart';
import 'intro/intro_screen.dart';
import 'main/main_page.dart';
import 'raven_merchant/raven_merchant_page.dart';
import 'setting/setting_page.dart';
import 'start_game/start_game_page.dart';

class AppRoutes {
  AppRoutes._();

  static const intro = '/';
  static const home = '/home';
  static const main = '/main';
  static const chat = '/chat';
  static const setting = '/setting';
  static const ravenMerchant = '/raven_merchant';
  static const startGame = '/start_game';
  static const game = '/game';

  /// 주소 → 화면 목록. main.dart의 MaterialApp이 이 목록을 써요.
  static final Map<String, WidgetBuilder> table = {
    intro: (_) => const IntroScreen(),
    home: (_) => const HomePage(),
    main: (_) => const MainPage(),
    chat: (_) => const ChatPage(),
    setting: (_) => const SettingPage(),
    ravenMerchant: (_) => const RavenMerchantPage(),
    startGame: (_) => const StartGamePage(),
    game: (_) => const GamePage(),
  };

  /// 지금까지 열린 화면을 모두 닫고 홈 화면 하나만 남겨요.
  /// (뒤로 가기를 눌러도 게임 화면이나 인트로로 돌아가지 않아요.)
  static void goHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(home, (_) => false);
  }
}
