import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/colors.dart';
import '../core/backup_service.dart';

class SettingsScreen extends StatelessWidget {
  final VoidCallback? onLock;

  const SettingsScreen({super.key, this.onLock});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (onLock != null)
            IconButton(
              icon: const Icon(Icons.lock_rounded),
              tooltip: 'Lock vault',
              onPressed: onLock,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.backup_rounded, color: primary),
            ),
            title: const Text(
              'Export Encrypted Backup',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: textLight,
              ),
            ),
            subtitle: const Text(
              'Save or share a backup file. Use your Master Password to restore later.',
              style: TextStyle(color: textGrey, fontSize: 13),
            ),
            onTap: () => _showExportDialog(context),
          ),
        ],
      ),
    );
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final passCtrl = TextEditingController();
    final obscure = ValueNotifier(true);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Encrypted Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your Master Password to create a backup file. You will need this password to restore.',
              style: TextStyle(color: textGrey, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<bool>(
              valueListenable: obscure,
              builder: (_, obs, __) => TextField(
                controller: passCtrl,
                obscureText: obs,
                style: const TextStyle(color: textLight),
                decoration: InputDecoration(
                  hintText: 'Master Password',
                  suffixIcon: IconButton(
                    icon: Icon(obs ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                    onPressed: () => obscure.value = !obscure.value,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (passCtrl.text.length >= 6) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );

    if (confirmed == true && passCtrl.text.length >= 6) {
      try {
        final payload = BackupService.createEncryptedBackupPayload(passCtrl.text);
        final dir = await getTemporaryDirectory();
        final fileName = 'savely_backup_${DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first}.dat';
        final file = File('${dir.path}/$fileName');
        await file.writeAsString(payload);

        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'Savely encrypted backup. Use your Master Password to restore.',
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup created. Share or save the file securely.'),
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } else if (confirmed == true && passCtrl.text.length < 6) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters')),
      );
    }
  }
}
