import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'app_state.dart';
import 'crypto_service.dart';
import 'storage_service.dart';

class BackupService {
  static const String backupVersion = 'savely_backup_v1';
  static const String _backupFileName = 'savely_backup.dat';

  /// إنشاء نسخة احتياطية (داخل التطبيق – جلسة مفتوحة).
  static Future<File> createBackup() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$_backupFileName');

    final data = _buildPayload(
      fullName: AppState.userFullName ?? '',
      passwords: AppState.passwords,
      notes: AppState.notes,
      cards: AppState.cards,
      files: AppState.files,
    );

    final encoded = jsonEncode(data);
    final encrypted = CryptoService.encryptText(encoded);
    await file.writeAsString(encrypted);

    return file;
  }

  /// استعادة من ملف (جلسة مفتوحة – نفس كلمة المرور).
  static Future<void> restoreBackup(File file) async {
    final encrypted = await file.readAsString();
    final raw = CryptoService.decryptText(encrypted);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    _applyPayload(decoded);
    await _persistAll();
  }

  /// فك تشفير نسخة احتياطية بكلمة مرور (من شاشة Login).
  static Map<String, dynamic> decryptBackupWithPassword(
      File file,
      String password,
      ) {
    final encrypted = file.readAsStringSync();
    final raw = CryptoService.decryptWithPassword(password, encrypted);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    final version = decoded['version'] as String?;
    if (version != backupVersion) {
      throw FormatException('Invalid backup or wrong password');
    }
    return decoded;
  }

  /// إنشاء payload مشفّر للتصدير.
  static String createEncryptedBackupPayload(String masterPassword) {
    final data = _buildPayload(
      fullName: AppState.userFullName ?? '',
      passwords: AppState.passwords,
      notes: AppState.notes,
      cards: AppState.cards,
      files: AppState.files,
    );
    final encoded = jsonEncode(data);
    return CryptoService.encryptWithPassword(masterPassword, encoded);
  }

  /// تطبيق بيانات على AppState (بدون حفظ).
  static void applyPayloadToAppState(Map<String, dynamic> payload) {
    _applyPayload(payload);
  }

  /// حفظ كل البيانات.
  static Future<void> persistAll() => _persistAll();

  // ================= INTERNAL =================

  static Map<String, dynamic> _buildPayload({
    required String fullName,
    required List<Map<String, dynamic>> passwords,
    required List<Map<String, dynamic>> notes,
    required List<Map<String, dynamic>> cards,
    required List<Map<String, dynamic>> files,
  }) {
    return {
      'version': backupVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'fullName': fullName,
      'passwords': passwords,
      'notes': notes,
      'cards': cards,
      'files': files,
    };
  }

  static void _applyPayload(Map<String, dynamic> decoded) {
    AppState.userFullName = decoded['fullName'] as String? ?? '';

    AppState.passwords
      ..clear()
      ..addAll(
        List<Map<String, dynamic>>.from(decoded['passwords'] ?? []),
      );

    AppState.notes
      ..clear()
      ..addAll(
        List<Map<String, dynamic>>.from(decoded['notes'] ?? []),
      );

    AppState.cards
      ..clear()
      ..addAll(
        List<Map<String, dynamic>>.from(decoded['cards'] ?? []),
      );

    AppState.files
      ..clear()
      ..addAll(
        List<Map<String, dynamic>>.from(decoded['files'] ?? []),
      );
  }

  static Future<void> _persistAll() async {
    await StorageService.saveFullName(AppState.userFullName ?? '');
    await StorageService.savePasswords(AppState.passwords);
    await StorageService.saveNotes(AppState.notes);
    await StorageService.saveCards(AppState.cards);
    await StorageService.saveFiles(AppState.files);
  }
}
