// presentation 계층: 까마귀 상인 화면 (로비에서 까마귀를 두 번 누르면 열려요)
//
// 올빼미 상인과 같은 상점 화면(ShopScreen)을 청록 강조색으로 써요(잼민이 상점 화면 12/20).
// 까마귀가 무엇을 얼마에 파는지(강화 목록과 값)는 아직 정하지 않아서, 목록은 비워 두고
// "준비 중"이라고 보여 줘요. 정해지면 ShopTab의 entries만 채우면 돼요.
import 'package:material_ui/material_ui.dart';

import '../shop/shop_screen.dart';

class RavenMerchantPage extends StatelessWidget {
  const RavenMerchantPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07080F),
      body: ShopScreen(
        merchant: ShopMerchant.raven,
        accent: ShopAccent.teal,
        merchantName: '까마귀 상인',
        line: '영혼 구슬을 모아 오면, 등불을 더 밝게 해 주지.',
        currencyIcon: 'icon_orb',
        currencyText: '0',
        onClose: () => Navigator.of(context).maybePop(),
        tabs: const [
          ShopTab(label: '강화', entries: [], actionLabel: '강화', emptyText: '강화 목록은 준비 중이에요.\n다음 버전에서 열려요.'),
        ],
        floor: [
          Positioned(
            left: 914,
            top: 574,
            width: 96,
            height: 108,
            child: Image.asset('assets/sprites/hero_down_0.png', fit: BoxFit.fill, filterQuality: FilterQuality.none),
          ),
        ],
      ),
    );
  }
}
