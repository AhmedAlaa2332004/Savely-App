import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

import '../home/home_screen.dart';
import 'create_account_screen.dart';
import 'restore_backup_screen.dart';
import 'reset_master_password_screen.dart';
import '../core/auth_guard.dart';
import '../core/crypto_service.dart';
import '../core/app_state.dart';
import '../theme/colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FlutterSecureStorage storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final TextEditingController passCtrl = TextEditingController();
  bool loading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    setState(() => loading = true);
    final savedHash = await storage.read(key: 'master_password');
    if (!mounted) return;

    if (savedHash == null) {
      setState(() => loading = false);
      return;
    }

    final inputHash =
    sha256.convert(utf8.encode(passCtrl.text)).toString();

    if (inputHash == savedHash) {
      CryptoService.setKeyFromPassword(passCtrl.text);
      await AppState.loadAll();
      AuthGuard.unlock();
      if (!mounted) return;
      _goHome();
    } else {
      setState(() => loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wrong master password')),
      );
    }
  }

  void _goHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              children: [
                const SizedBox(height: 48),

                // Logo Container
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cardBorder),
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 40,
                    color: primary,
                  ),
                ),

                const SizedBox(height: 32),

                const Text(
                  'Welcome back',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: textLight,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Enter your master password to unlock',
                  style: TextStyle(color: textGrey, fontSize: 15),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 40),

                // Password Field
                TextField(
                  controller: passCtrl,
                  obscureText: _obscurePassword,
                  style:
                  const TextStyle(color: textLight, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Master Password',
                    prefixIcon: const Icon(Icons.key_rounded,
                        color: textMuted),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: textMuted,
                      ),
                      onPressed: () => setState(() =>
                      _obscurePassword =
                      !_obscurePassword),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Unlock Button
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                    ),
                    child: loading
                        ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                        AlwaysStoppedAnimation<Color>(
                            Colors.white),
                      ),
                    )
                        : const Text(
                      'Unlock',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Create Account
                TextButton.icon(
                  onPressed: loading
                      ? null
                      : () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const CreateAccountScreen(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.person_add_rounded,
                    size: 20,
                    color: primary,
                  ),
                  label: const Text(
                    'New user? Create account',
                    style: TextStyle(color: primary),
                  ),
                ),

                // Restore Backup
                TextButton.icon(
                  onPressed: loading
                      ? null
                      : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const RestoreBackupScreen(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.restore_rounded,
                    size: 20,
                    color: primary,
                  ),
                  label: const Text(
                    'Existing user? Restore from backup',
                    style: TextStyle(color: primary),
                  ),
                ),

                // Reset Password
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const ResetMasterPasswordScreen(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.lock_reset_rounded,
                    size: 20,
                    color: textGrey,
                  ),
                  label: const Text(
                    'Reset Master Password',
                    style: TextStyle(color: textGrey),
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
