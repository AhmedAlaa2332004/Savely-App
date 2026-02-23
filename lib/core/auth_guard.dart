import 'app_state.dart';
import 'crypto_service.dart';

class AuthGuard {
  static bool unlocked = false;

  static void unlock() {
    unlocked = true;
  }

  /// قفل: مسح المفتاح والبيانات من الذاكرة.
  static void lock() {
    unlocked = false;
    CryptoService.clearKey();
    AppState.clear();
  }
}
