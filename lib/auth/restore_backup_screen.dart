import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';

import '../home/home_screen.dart';
import '../core/auth_guard.dart';
import '../core/crypto_service.dart';
import '../core/backup_service.dart';
import '../theme/colors.dart';

class RestoreBackupScreen extends StatefulWidget {
  const RestoreBackupScreen({super.key});

  @override
  State<RestoreBackupScreen> createState() => _RestoreBackupScreenState();
}

class _RestoreBackupScreenState extends State<RestoreBackupScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String? _pickedPath;
  final TextEditingController _passCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;
    setState(() {
      _pickedPath = result.files.single.path;
      _error = null;
    });
  }

  Future<void> _restore() async {
    if (_pickedPath == null || _pickedPath!.isEmpty) {
      setState(() => _error = 'Please select a backup file');
      return;
    }
    final password = _passCtrl.text;
    if (password.length < 6) {
      setState(() => _error = 'Enter the password used for this backup');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final file = File(_pickedPath!);
      if (!await file.exists()) {
        setState(() {
          _error = 'File not found';
          _loading = false;
        });
        return;
      }

      final payload = BackupService.decryptBackupWithPassword(file, password);

      final hash = sha256.convert(utf8.encode(password)).toString();
      await _storage.write(key: 'master_password', value: hash);

      CryptoService.setKeyFromPassword(password);
      BackupService.applyPayloadToAppState(payload);
      await BackupService.persistAll();

      AuthGuard.unlock();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _error = 'Wrong password or invalid backup file';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Restore from backup'),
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
                const Text(
                  'Select your encrypted backup file and enter the Master Password you used when creating it.',
                  style: TextStyle(color: textGrey, fontSize: 15),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _pickFile,
                  icon: const Icon(Icons.folder_open_rounded),
                  label: Text(_pickedPath != null
                      ? _pickedPath!.split(RegExp(r'[/\\]')).last
                      : 'Select backup file'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textLight,
                    side: const BorderSide(color: cardBorder),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscurePassword,
                  style: const TextStyle(color: textLight, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Master Password for this backup',
                    prefixIcon: const Icon(Icons.key_rounded, color: textMuted),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: textMuted,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFEF4444), fontSize: 14),
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _restore,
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
                            'Restore',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
