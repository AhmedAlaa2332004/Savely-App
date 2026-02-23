import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../core/app_state.dart';
import '../core/backup_service.dart';
import '../theme/colors.dart';
import '../widgets/empty_state.dart';

class DataVaultScreen extends StatefulWidget {
  final VoidCallback? onLock;

  const DataVaultScreen({super.key, this.onLock});

  @override
  State<DataVaultScreen> createState() => _DataVaultScreenState();
}

class _DataVaultScreenState extends State<DataVaultScreen> {
  final ImagePicker picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Data Vault'),
        actions: [
          if (widget.onLock != null)
            IconButton(
              icon: const Icon(Icons.lock_rounded),
              tooltip: 'Lock vault',
              onPressed: widget.onLock,
            ),
          IconButton(
            icon: const Icon(Icons.backup_rounded),
            tooltip: 'Create Backup',
            onPressed: _createBackup,
          ),
          IconButton(
            icon: const Icon(Icons.restore_rounded),
            tooltip: 'Restore Backup',
            onPressed: _restoreBackup,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pickImage,
        child: const Icon(Icons.add_rounded),
      ),
      body: AppState.files.isEmpty
          ? const EmptyState(
        icon: Icons.folder_rounded,
        title: 'No files yet',
        subtitle: 'Add images from your gallery with +',
      )
          : GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 88),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1,
        ),
        itemCount: AppState.files.length,
        itemBuilder: (_, i) {
          final file = AppState.files[i];

          return GestureDetector(
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VaultItemScreen(
                    filePath: file['path'],
                    index: i,
                  ),
                ),
              );

              if (result != null) {
                setState(() {});
              }
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: cardBorder),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.file(
                  File(file['path']),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final newPath =
        '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';

    final saved = await File(picked.path).copy(newPath);

    setState(() {
      AppState.files.add({'path': saved.path});
    });

    await AppState.saveFiles();
  }

  Future<void> _createBackup() async {
    final file = await BackupService.createBackup();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Backup saved:\n${file.path}'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _restoreBackup() async {
    final dir = await getApplicationDocumentsDirectory();
    if (!mounted) return;
    final file = File('${dir.path}/savely_backup.dat');

    if (!await file.exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No backup found')),
      );
      return;
    }

    await BackupService.restoreBackup(file);
    await AppState.loadAll();
    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Backup restored successfully')),
    );
  }
}

/* ================= FULL SCREEN VIEW ================= */

class VaultItemScreen extends StatelessWidget {
  final String filePath;
  final int index;

  const VaultItemScreen({
    super.key,
    required this.filePath,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_rounded),
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Delete Image?'),
                  content: const Text(
                      'Are you sure you want to permanently delete this image?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final file = File(filePath);
                        if (await file.exists()) {
                          await file.delete();
                        }

                        AppState.files.removeAt(index);
                        await AppState.saveFiles();

                        Navigator.pop(context); // close dialog
                        Navigator.pop(context, true); // go back
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Image.file(File(filePath)),
        ),
      ),
    );
  }
}
