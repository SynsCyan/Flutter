// presentation 계층: 설정 화면(주소 /setting)
//
// 12/23부터 로비와 게임 멈춤 창에서는 설정 창(SettingsPanel)을 그 자리에 띄워요.
// 이 화면은 주소로 바로 들어올 때를 위해 같은 창을 가운데 보여 줘요.
import 'package:material_ui/material_ui.dart';

import 'settings_panel.dart';

class SettingPage extends StatelessWidget {
  const SettingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05040A),
      body: Center(child: SettingsPanel(onClose: () => Navigator.of(context).maybePop())),
    );
  }
}
