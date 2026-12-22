// presentation 계층: 화면 이동(동선) 지도
//
// 화면마다 "주소(이름)"를 붙여 두고, 버튼을 누르면 그 주소로 이동해요.
// 예) Navigator.pushNamed(context, AppRoutes.chat) → 채팅 화면이 열려요.
//
// 동선:
//   인트로 --START--> 메인(로비)
//   메인 --> 인트로(집 그림) / 설정(톱니바퀴) / 까마귀 상인(까마귀)
//   메인 --가운데 철문--> 1층 게임(무기방) --계단--> 클리어 창 --> 메인
//   (홈 화면은 로비로 바뀌어서 없앴어요. 채팅 화면은 주소만 남겨 뒀어요.)
import 'package:material_ui/material_ui.dart';

import '../domain/game/character.dart';
import 'chat/chat_page.dart';
import 'game/game_page.dart';
import 'intro/intro_screen.dart';
import 'main/main_page.dart';
import 'raven_merchant/raven_merchant_page.dart';
import 'setting/setting_page.dart';

class AppRoutes {
  AppRoutes._();

  static const intro = '/';
  static const main = '/main';
  static const chat = '/chat';
  static const setting = '/setting';
  static const ravenMerchant = '/raven_merchant';
  static const game = '/game';

  /// 주소 → 화면 목록. main.dart의 MaterialApp이 이 목록을 써요.
  static final Map<String, WidgetBuilder> table = {
    intro: (_) => const IntroScreen(),
    main: (_) => const MainPage(),
    chat: (_) => const ChatPage(),
    setting: (_) => const SettingPage(),
    ravenMerchant: (_) => const RavenMerchantPage(),
    // 로비에서 고른 캐릭터를 arguments로 받아요(12/22).
    game: (context) => GamePage(character: ModalRoute.of(context)?.settings.arguments as Character?),
  };

  /// 지금까지 열린 화면을 모두 닫고 메인(로비) 하나만 남겨요.
  /// (뒤로 가기를 눌러도 게임 화면이나 인트로로 돌아가지 않아요.)
  static void goHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(main, (_) => false);
  }
}
