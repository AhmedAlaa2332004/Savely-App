import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'crypto_service.dart';

class StorageService {
  static final FlutterSecureStorage _storage =
  FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  // ================= KEYS =================
  static const _keyPasswords = 'passwords';
  static const _keyNotes = 'notes';
  static const _keyCards = 'cards';
  static const _keyFiles = 'files';
  static const _keyFullName = 'user_full_name';

  // ================= PASSWORDS =================
  static Future<void> savePasswords(List<Map<String, dynamic>> data) async {
    final encrypted = data.map((e) => {
      'title': CryptoService.encryptText(e['title']),
      'username': CryptoService.encryptText(e['username']),
      'password': CryptoService.encryptText(e['password']),
    }).toList();

    await _storage.write(
      key: _keyPasswords,
      value: jsonEncode(encrypted),
    );
  }

  static Future<List<Map<String, dynamic>>> loadPasswords() async {
    final raw = await _storage.read(key: _keyPasswords);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List;
    return decoded.map((e) => {
      'title': CryptoService.decryptText(e['title']),
      'username': CryptoService.decryptText(e['username']),
      'password': CryptoService.decryptText(e['password']),
      'visible': false,
    }).toList();
  }

  // ================= NOTES =================
  static Future<void> saveNotes(List<Map<String, dynamic>> data) async {
    final encrypted = data.map((e) => {
      'title': CryptoService.encryptText(e['title']),
      'content': CryptoService.encryptText(e['content']),
    }).toList();

    await _storage.write(
      key: _keyNotes,
      value: jsonEncode(encrypted),
    );
  }

  static Future<List<Map<String, dynamic>>> loadNotes() async {
    final raw = await _storage.read(key: _keyNotes);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List;
    return decoded.map((e) => {
      'title': CryptoService.decryptText(e['title']),
      'content': CryptoService.decryptText(e['content']),
    }).toList();
  }

  // ================= CARDS =================
  static Future<void> saveCards(List<Map<String, dynamic>> data) async {
    final encrypted = data.map((e) => {
      'bank': CryptoService.encryptText(e['bank']),
      'number': CryptoService.encryptText(e['number']),
      'holder': CryptoService.encryptText(e['holder']),
    }).toList();

    await _storage.write(
      key: _keyCards,
      value: jsonEncode(encrypted),
    );
  }

  static Future<List<Map<String, dynamic>>> loadCards() async {
    final raw = await _storage.read(key: _keyCards);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List;
    return decoded.map((e) => {
      'bank': CryptoService.decryptText(e['bank']),
      'number': CryptoService.decryptText(e['number']),
      'holder': CryptoService.decryptText(e['holder']),
    }).toList();
  }

  // ================= FILES =================
  static Future<void> saveFiles(List<Map<String, dynamic>> data) async {
    await _storage.write(
      key: _keyFiles,
      value: jsonEncode(data),
    );
  }

  static Future<List<Map<String, dynamic>>> loadFiles() async {
    final raw = await _storage.read(key: _keyFiles);
    if (raw == null) return [];

    return List<Map<String, dynamic>>.from(jsonDecode(raw));
  }

  /// مسح كل بيانات القبو (لإنشاء حساب جديد – تجنّب فك تشفير بيانات قديمة بمفتاح جديد).
  static Future<void> clearVaultData() async {
    await _storage.delete(key: _keyPasswords);
    await _storage.delete(key: _keyNotes);
    await _storage.delete(key: _keyCards);
    await _storage.delete(key: _keyFiles);
    await _storage.delete(key: _keyFullName);
  }

  // ================= FULL NAME (مشفّر – يتطلب جلسة مفتوحة) =================
  static Future<void> saveFullName(String fullName) async {
    await _storage.write(
      key: _keyFullName,
      value: CryptoService.encryptText(fullName),
    );
  }

  static Future<String?> loadFullName() async {
    final raw = await _storage.read(key: _keyFullName);
    if (raw == null) return null;
    return CryptoService.decryptText(raw);
  }
}
