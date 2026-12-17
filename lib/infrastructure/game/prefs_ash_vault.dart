// infrastructure 계층: 바친 재를 휴대폰 안에 저장하기
//
// 제단에 바친 재는 게임을 껐다 켜도 남아야 해서 휴대폰 안 저장소
// (shared_preferences)에 적어 둬요. domain의 AshVault 약속을 지켜요.
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/game/altar.dart';

class PrefsAshVault implements AshVault {
  static const _key = 'offered_ash_total';

  @override
  Future<int> total() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key) ?? 0;
  }

  @override
  Future<void> add(int amount) async {
    if (amount <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, (prefs.getInt(_key) ?? 0) + amount);
  }
}

/// 테스트나 미리보기에서 쓰는, 저장하지 않는 보관함.
class MemoryAshVault implements AshVault {
  int _total = 0;

  @override
  Future<int> total() async => _total;

  @override
  Future<void> add(int amount) async => _total += amount;
}
