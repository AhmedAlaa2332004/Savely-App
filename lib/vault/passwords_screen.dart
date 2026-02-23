import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/colors.dart';
import '../core/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/scale_fade.dart';

class PasswordsScreen extends StatefulWidget {
  final VoidCallback? onLock;

  const PasswordsScreen({super.key, this.onLock});

  @override
  State<PasswordsScreen> createState() => _PasswordsScreenState();
}

class _PasswordsScreenState extends State<PasswordsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  List<Map<String, dynamic>> get _filteredPasswords {
    if (_query.isEmpty) return AppState.passwords;
    return AppState.passwords.where((item) {
      final title = item['title'].toString().toLowerCase();
      final user = item['username'].toString().toLowerCase();
      return title.contains(_query) || user.contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredPasswords;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Passwords'),
        actions: [
          if (widget.onLock != null)
            IconButton(
              icon: const Icon(Icons.lock_rounded),
              onPressed: widget.onLock,
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search passwords...',
                prefixIcon:
                const Icon(Icons.search_rounded, color: textMuted),
                filled: true,
                fillColor: surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addPassword,
        child: const Icon(Icons.add_rounded),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: list.isEmpty
            ? EmptyState(
          icon: _query.isEmpty
              ? Icons.key_rounded
              : Icons.search_off_rounded,
          title: _query.isEmpty ? 'No passwords yet' : 'No results',
          subtitle: _query.isEmpty
              ? 'Add your first entry with +'
              : 'Try a different keyword',
        )
            : ListView.builder(
          padding: const EdgeInsets.only(bottom: 120),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final item = list[i];

            return Dismissible(
              key: ValueKey(item),
              direction: DismissDirection.horizontal,

              // 👉 Swipe Right = Edit
              background: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.only(left: 24),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),

              // 👈 Swipe Left = Delete
              secondaryBackground: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.only(right: 24),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.delete_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),

              confirmDismiss: (direction) async {
                if (direction == DismissDirection.startToEnd) {
                  _editPassword(item, i);
                  return false;
                } else {
                  return await _confirmDelete();
                }
              },

              onDismissed: (_) async {
                setState(() {
                  AppState.passwords.removeAt(i);
                });
                await AppState.savePasswords();
              },

              child: ScaleFade(
                index: i,
                child: _passwordCard(item),
              ),
            );
          },
        ),
      ),
    );
  }

  // ================= PASSWORD CARD =================
  Widget _passwordCard(Map<String, dynamic> item) {
    final visible = item['visible'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [primary, primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.lock_rounded,
                    color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: textLight,
                      ),
                    ),
                    Text(
                      item['username'],
                      style: const TextStyle(color: textGrey),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: textMuted,
                ),
                onPressed: () =>
                    setState(() => item['visible'] = !visible),
              ),
              IconButton(
                icon:
                const Icon(Icons.copy_rounded, color: textMuted),
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: item['password']),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password copied'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
          if (visible) ...[
            const SizedBox(height: 10),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: surfaceElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item['password'],
                style: const TextStyle(
                  fontFamily: 'monospace',
                  color: textGrey,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ================= ADD =================
  void _addPassword() {
    _openEditor();
  }

  // ================= EDIT =================
  void _editPassword(Map<String, dynamic> item, int index) {
    _openEditor(item: item, index: index);
  }

  void _openEditor({Map<String, dynamic>? item, int? index}) {
    final titleCtrl =
    TextEditingController(text: item?['title'] ?? '');
    final userCtrl =
    TextEditingController(text: item?['username'] ?? '');
    final passCtrl =
    TextEditingController(text: item?['password'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                index == null ? 'New Password' : 'Edit Password',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: titleCtrl,
                decoration:
                const InputDecoration(hintText: 'Service'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: userCtrl,
                decoration:
                const InputDecoration(hintText: 'Username'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration:
                const InputDecoration(hintText: 'Password'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  setState(() {
                    if (index == null) {
                      AppState.passwords.add({
                        'title': titleCtrl.text.trim(),
                        'username': userCtrl.text.trim(),
                        'password': passCtrl.text.trim(),
                        'visible': false,
                      });
                    } else {
                      AppState.passwords[index] = {
                        'title': titleCtrl.text.trim(),
                        'username': userCtrl.text.trim(),
                        'password': passCtrl.text.trim(),
                        'visible': false,
                      };
                    }
                  });
                  await AppState.savePasswords();
                  if (!context.mounted) return;
                  Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  // ================= DELETE CONFIRM =================
  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete password'),
        content:
        const Text('Are you sure you want to delete this entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style:
            ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
