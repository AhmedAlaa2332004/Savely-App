import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:file_picker/file_picker.dart';

import '../auth/login_screen.dart';
import '../core/auth_guard.dart';
import '../core/crypto_service.dart';
import '../core/app_state.dart';
import '../core/backup_service.dart';
import '../core/storage_service.dart';
import '../theme/colors.dart';

class ResetMasterPasswordScreen extends StatefulWidget {
  const ResetMasterPasswordScreen({super.key});

  @override
  State<ResetMasterPasswordScreen> createState() => _ResetMasterPasswordScreenState();
}

class _ResetMasterPasswordScreenState extends State<ResetMasterPasswordScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  int _step = 1;
  final TextEditingController _oldPassCtrl = TextEditingController();
  final TextEditingController _newPassCtrl = TextEditingController();
  String? _backupPath;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _loading = false;
  String? _error;

  Future<void> _verifyByPassword() async {
    final oldPass = _oldPassCtrl.text;
    if (oldPass.length < 6) {
      setState(() => _error = 'Enter your current Master Password');
      return;
    }
    final savedHash = await _storage.read(key: 'master_password');
    if (savedHash == null) {
      setState(() => _error = 'No account found');
      return;
    }
    final inputHash = sha256.convert(utf8.encode(oldPass)).toString();
    if (inputHash != savedHash) {
      setState(() => _error = 'Wrong password');
      return;
    }
    setState(() {
      _error = null;
      _step = 2;
    });
  }

  Future<void> _verifyByBackup() async {
    if (_backupPath == null) {
      setState(() => _error = 'Select your backup file first');
      return;
    }
    final password = _oldPassCtrl.text;
    if (password.length < 6) {
      setState(() => _error = 'Enter the backup password');
      return;
    }
    setState(() => _loading = true);
    try {
      final file = File(_backupPath!);
      final payload = BackupService.decryptBackupWithPassword(file, password);
      CryptoService.setKeyFromPassword(password);
      BackupService.applyPayloadToAppState(payload);
      setState(() {
        _error = null;
        _step = 2;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Wrong password or invalid file';
        _loading = false;
      });
    }
  }

  Future<void> _pickBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;
    setState(() {
      _backupPath = result.files.single.path;
      _error = null;
    });
  }

  Future<void> _setNewPassword() async {
    final newPass = _newPassCtrl.text;
    if (newPass.length < 6) {
      setState(() => _error = 'New password must be at least 6 characters');
      return;
    }

    setState(() => _loading = true);

    try {
      if (_step == 2 && _backupPath != null) {
        // We already have AppState from backup; just need to re-encrypt with new key
      } else {
        final oldPass = _oldPassCtrl.text;
        CryptoService.setKeyFromPassword(oldPass);
        await AppState.loadAll();
      }

      final newHash = sha256.convert(utf8.encode(newPass)).toString();
      await _storage.write(key: 'master_password', value: newHash);

      CryptoService.setKeyFromPassword(newPass);
      await StorageService.saveFullName(AppState.userFullName ?? '');
      await StorageService.savePasswords(AppState.passwords);
      await StorageService.saveNotes(AppState.notes);
      await StorageService.saveCards(AppState.cards);
      await StorageService.saveFiles(AppState.files);

      CryptoService.clearKey();
      AuthGuard.lock();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _error = 'Something went wrong. Try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reset Master Password'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [bgGradientStart, bgGradientEnd],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Text(
                  _step == 1
                      ? 'Verify your identity with your current Master Password, or by restoring from an encrypted backup.'
                      : 'Choose a new Master Password. Your data will be re-encrypted.',
                  style: const TextStyle(color: textGrey, fontSize: 15),
                ),
                const SizedBox(height: 24),
                if (_step == 1) ...[
                  TextField(
                    controller: _oldPassCtrl,
                    obscureText: _obscureOld,
                    style: const TextStyle(color: textLight, fontSize: 16),
                    decoration: InputDecoration(
                      hintText: 'Current Master Password',
                      prefixIcon: const Icon(Icons.key_rounded, color: textMuted),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureOld ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          color: textMuted,
                        ),
                        onPressed: () => setState(() => _obscureOld = !_obscureOld),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _pickBackupFile,
                    icon: const Icon(Icons.folder_open_rounded, size: 20),
                    label: Text(_backupPath != null
                        ? 'Backup selected'
                        : 'Or: Select backup file'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textGrey,
                      side: const BorderSide(color: cardBorder),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _loading ? null : _verifyByPassword,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Verify with password'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _loading ? null : _verifyByBackup,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primary,
                            side: const BorderSide(color: primary),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Verify with backup'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  TextField(
                    controller: _newPassCtrl,
                    obscureText: _obscureNew,
                    style: const TextStyle(color: textLight, fontSize: 16),
                    decoration: InputDecoration(
                      hintText: 'New Master Password (min 6)',
                      prefixIcon: const Icon(Icons.lock_rounded, color: textMuted),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          color: textMuted,
                        ),
                        onPressed: () => setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _setNewPassword,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _loading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              'Set new password',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFEF4444), fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
