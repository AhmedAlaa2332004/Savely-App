# Savely — Production-Grade Offline Security Architecture (Biometric + Encryption)

## 1) Security Goals

- Keep Savely **100% offline** (no APIs/cloud).
- Keep encryption as the primary control (biometric must **not** bypass cryptography).
- Never persist raw master password.
- Use biometric only to unlock a locally protected encryption key path.
- Re-authenticate before exposing high-risk card secrets.

---

## 2) Core Crypto Model

Use a **two-key model**:

1. **Vault Data Encryption Key (DEK)**
   - Random 256-bit key generated once at vault creation.
   - Used for AES-GCM encryption/decryption of all vault records.

2. **Key Encryption Key (KEK) derived from Master Password**
   - Derived with PBKDF2-HMAC-SHA256 (or Argon2id if available).
   - Input: master password + per-user random salt.
   - Output: 256-bit key.

Store:
- `salt` (non-secret) in secure/local storage.
- `encryptedDEK_for_password` = AES-GCM(KEK, DEK).
- `passwordVerifier` = HMAC/Hash derived from KEK context (not raw password).

Result: master password is never stored. Only a verifier and encrypted key material are persisted.

---

## 3) Biometric Unlock Design (without bypassing encryption)

When user enables biometrics after successful password login:

1. Decrypt DEK in memory using password-derived KEK.
2. Create a **biometric wrapping key alias** via platform keystore (through `flutter_secure_storage` options + `local_auth` gate).
3. Store `encryptedDEK_for_biometric` in secure storage, protected by keystore/biometric-backed access control.
4. Zeroize temporary buffers where possible.

On app launch (biometric enabled):

1. Prompt biometric (`local_auth.authenticate`).
2. If success, read biometric-protected blob from `flutter_secure_storage`.
3. Recover DEK into memory and unlock vault.
4. If fail/cancel/unavailable, fallback to password flow.

Important: biometric only authorizes access to wrapped DEK; data still requires DEK decryption path.

---

## 4) Storage Strategy

Persist only:

- `vault.salt` (random salt)
- `vault.passwordVerifier`
- `vault.encryptedDEK.passwordPath`
- `vault.encryptedDEK.biometricPath` (only if enabled)
- `vault.biometricEnabled` flag
- Encrypted vault records (AES-GCM ciphertext + nonce + tag)

Never persist:

- Raw master password
- Plaintext card number/CVV/expiry
- Long-lived decrypted card payload caches

---

## 5) App Lifecycle + Locking

- On app start:
  - If biometric enabled -> biometric prompt immediately.
  - Else show master password unlock.
- On `AppLifecycleState.paused/inactive`:
  - Mark session as locked.
  - Clear sensitive in-memory view models.
- On `resumed` and locked:
  - Auto prompt biometric if enabled.
  - Fallback to password.

Use short-lived in-memory session token (not persisted) indicating unlocked vault state.

---

## 6) Cards Screen Protection Model

### List View
- Show masked card number only (e.g. `•••• •••• •••• 1543`).
- Avoid decrypting full PAN for list tiles if not needed.

### Details View (high sensitivity)
Require step-up auth each time user opens details:

1. If biometric enabled -> biometric prompt.
2. Else -> master password confirmation (verify via KEK/verifier, not raw compare).
3. On success decrypt and display full PAN/expiry/CVV.
4. On screen dispose or app background:
   - wipe text controllers/state objects
   - clear decrypted fields from provider/bloc state
   - require re-auth next time

Optional: auto-redact fields after timeout (e.g., 30s).

---

## 7) Flutter Implementation Structure

```text
lib/
  security/
    crypto_service.dart           # PBKDF2/AES-GCM, key wrapping
    vault_key_manager.dart        # DEK lifecycle, secure storage IO
    biometric_service.dart        # local_auth wrapper
    auth_orchestrator.dart        # launch/resume unlock logic
    memory_guard.dart             # best-effort zeroization helpers
  features/
    settings/
      biometric_settings_controller.dart
    cards/
      cards_list_screen.dart      # masked previews
      card_details_guard.dart     # step-up auth gate
      card_details_screen.dart    # sensitive rendering with auto-clear
```

---

## 8) Example Snippets

## 8.1 Dependencies

```yaml
dependencies:
  local_auth: ^2.2.0
  flutter_secure_storage: ^9.2.2
  cryptography: ^2.7.0
```

## 8.2 Key Derivation + AES-GCM

```dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class CryptoService {
  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 210000,
    bits: 256,
  );

  static final _aesGcm = AesGcm.with256bits();

  Future<SecretKey> deriveKek({
    required String masterPassword,
    required Uint8List salt,
  }) async {
    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: masterPassword,
      nonce: salt,
    );
    return secretKey;
  }

  Future<Map<String, String>> encryptKeyMaterial({
    required SecretKey wrappingKey,
    required Uint8List plaintext,
  }) async {
    final nonce = _aesGcm.newNonce();
    final box = await _aesGcm.encrypt(
      plaintext,
      secretKey: wrappingKey,
      nonce: nonce,
    );

    return {
      'nonce': base64Encode(nonce),
      'cipher': base64Encode(box.cipherText),
      'tag': base64Encode(box.mac.bytes),
    };
  }
}
```

## 8.3 Biometric Service

```dart
import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication _auth;
  BiometricService(this._auth);

  Future<bool> canUseBiometric() async {
    return await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
  }

  Future<bool> authenticateForUnlock() async {
    return _auth.authenticate(
      localizedReason: 'Unlock Savely vault',
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
        useErrorDialogs: true,
      ),
    );
  }
}
```

## 8.4 Secure Storage Strategy

```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class VaultKeyStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  Future<void> saveBiometricWrappedDek(String value) async {
    await _storage.write(key: 'vault.encryptedDEK.biometricPath', value: value);
  }

  Future<String?> readBiometricWrappedDek() {
    return _storage.read(key: 'vault.encryptedDEK.biometricPath');
  }
}
```

## 8.5 Card Masking Helper

```dart
String maskCardNumber(String raw) {
  final digits = raw.replaceAll(RegExp(r'\s+'), '');
  if (digits.length < 4) return '••••';
  final last4 = digits.substring(digits.length - 4);
  return '•••• •••• •••• $last4';
}
```

## 8.6 Step-Up Auth Guard for Card Details

```dart
Future<bool> verifyBeforeCardReveal({
  required bool biometricEnabled,
  required BiometricService biometrics,
  required Future<bool> Function() verifyMasterPassword,
}) async {
  if (biometricEnabled) {
    final ok = await biometrics.authenticateForUnlock();
    if (ok) return true;
  }
  return verifyMasterPassword();
}
```

---

## 9) Platform Notes

### Android
- Use `FragmentActivity` if required by `local_auth` setup.
- Ensure `USE_BIOMETRIC` permission.
- Prefer hardware-backed keystore if available.

### iOS
- Set `NSFaceIDUsageDescription`.
- Use Keychain accessibility class that matches UX/security needs.

---

## 10) Hardening Best Practices

- Prefer AES-GCM over CBC for integrity.
- Use unique random nonce per encryption operation.
- Rotate DEK on master password reset (rewrap + optional data re-encrypt policy).
- Rate-limit unlock attempts with small local backoff.
- Clear clipboard and disable screenshots on sensitive screens if product permits.
- Avoid logging secrets (`debugPrint` redaction).
- Add unit tests for:
  - KEK derivation determinism with same salt/password
  - decrypt fail on wrong password/modified tag
  - biometric fallback behavior
  - card masking + detail guard behavior

---

## 11) Recommended Unlock Flow (End-to-End)

1. First setup:
   - User sets master password.
   - Generate salt + DEK.
   - Derive KEK from password.
   - Store encrypted DEK (password path) + verifier.

2. Login with password:
   - Derive KEK and verify.
   - Decrypt DEK into memory.

3. Enable biometric:
   - Prompt biometric confirmation.
   - Store biometric-wrapped DEK.
   - Set biometric-enabled flag.

4. Next launches:
   - If biometric enabled, prompt biometric.
   - On success, unwrap DEK and unlock.
   - On failure/cancel -> password fallback.

5. Card details access:
   - Always step-up authenticate.
   - Decrypt sensitive fields only after success.
   - Clear state on exit/background.

This preserves strong local encryption while delivering production-grade biometric UX.
