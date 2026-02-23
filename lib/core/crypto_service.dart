import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

/// التشفير يعتمد على Master Password فقط – لا مفتاح ثابت.
/// المفتاح يُشتق من الباسورد في الذاكرة ويُمسح عند القفل.
class CryptoService {
  static Key? _sessionKey;
  static IV? _sessionIv;
  static Encrypter? _encrypter;

  static const _ivSalt = 'savely-vault-iv';

  /// اشتقاق مفتاح 32 بايت و IV 16 بايت من Master Password (SHA-256).
  static void setKeyFromPassword(String masterPassword) {
    final keyBytes = sha256.convert(utf8.encode(masterPassword)).bytes;
    final ivBytes = sha256.convert(utf8.encode(masterPassword + _ivSalt)).bytes.take(16).toList();
    _sessionKey = Key(Uint8List.fromList(keyBytes));
    _sessionIv = IV(Uint8List.fromList(ivBytes));
    _encrypter = Encrypter(AES(_sessionKey!));
  }

  /// مسح المفتاح من الذاكرة عند القفل.
  static void clearKey() {
    _sessionKey = null;
    _sessionIv = null;
    _encrypter = null;
  }

  static bool get isReady => _encrypter != null && _sessionIv != null;

  static String encryptText(String text) {
    if (!isReady) throw StateError('CryptoService: key not set (app locked)');
    return _encrypter!.encrypt(text, iv: _sessionIv!).base64;
  }

  static String decryptText(String encrypted) {
    if (!isReady) throw StateError('CryptoService: key not set (app locked)');
    return _encrypter!.decrypt64(encrypted, iv: _sessionIv!);
  }

  /// تشفير/فك تشفير باستخدام كلمة مرور معيّنة (للملفات والاستعادة بدون جلسة).
  static String encryptWithPassword(String password, String plainText) {
    final keyBytes = sha256.convert(utf8.encode(password)).bytes;
    final ivBytes = sha256.convert(utf8.encode(password + _ivSalt)).bytes.take(16).toList();
    final key = Key(Uint8List.fromList(keyBytes));
    final iv = IV(Uint8List.fromList(ivBytes));
    final encrypter = Encrypter(AES(key));
    return encrypter.encrypt(plainText, iv: iv).base64;
  }

  static String decryptWithPassword(String password, String cipherText) {
    final keyBytes = sha256.convert(utf8.encode(password)).bytes;
    final ivBytes = sha256.convert(utf8.encode(password + _ivSalt)).bytes.take(16).toList();
    final key = Key(Uint8List.fromList(keyBytes));
    final iv = IV(Uint8List.fromList(ivBytes));
    final encrypter = Encrypter(AES(key));
    return encrypter.decrypt64(cipherText, iv: iv);
  }
}
