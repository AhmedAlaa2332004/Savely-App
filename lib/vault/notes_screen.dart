import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../theme/colors.dart';
import '../widgets/empty_state.dart';

class NotesScreen extends StatefulWidget {
  final VoidCallback? onLock;

  const NotesScreen({super.key, this.onLock});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  List<Map<String, dynamic>> get _filteredNotes {
    if (_query.isEmpty) return AppState.notes;
    return AppState.notes.where((note) {
      final title = note['title'].toString().toLowerCase();
      final content = note['content'].toString().toLowerCase();
      return title.contains(_query) || content.contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredNotes;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Notes'),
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
                hintText: 'Search notes...',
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
        onPressed: _addNote,
        child: const Icon(Icons.add_rounded),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: list.isEmpty
            ? EmptyState(
          icon: _query.isEmpty
              ? Icons.note_rounded
              : Icons.search_off_rounded,
          title: _query.isEmpty ? 'No notes yet' : 'No results',
          subtitle: _query.isEmpty
              ? 'Add your first note with +'
              : 'Try a different keyword',
        )
            : ListView.builder(
          padding: const EdgeInsets.only(bottom: 120),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final note = list[i];

            return Dismissible(
              key: ValueKey(note),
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
                  _editNote(note, i);
                  return false;
                } else {
                  return await _confirmDelete();
                }
              },

              onDismissed: (_) async {
                setState(() {
                  AppState.notes.removeAt(i);
                });
                await AppState.saveNotes();
              },

              child: _noteCard(note),
            );
          },
        ),
      ),
    );
  }

  // ================= NOTE CARD =================
  Widget _noteCard(Map<String, dynamic> note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.note_rounded,
              color: primary, size: 22),
        ),
        title: Text(
          note['title'],
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: textLight,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            note['content'],
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: textGrey),
          ),
        ),
      ),
    );
  }

  // ================= ADD =================
  void _addNote() {
    _openEditor();
  }

  // ================= EDIT =================
  void _editNote(Map<String, dynamic> note, int index) {
    _openEditor(note: note, index: index);
  }

  void _openEditor({Map<String, dynamic>? note, int? index}) {
    final titleCtrl =
    TextEditingController(text: note?['title'] ?? '');
    final bodyCtrl =
    TextEditingController(text: note?['content'] ?? '');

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
                index == null ? 'New Note' : 'Edit Note',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: titleCtrl,
                decoration:
                const InputDecoration(hintText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 5,
                decoration:
                const InputDecoration(hintText: 'Note content'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  setState(() {
                    if (index == null) {
                      AppState.notes.add({
                        'title': titleCtrl.text.trim(),
                        'content': bodyCtrl.text.trim(),
                      });
                    } else {
                      AppState.notes[index] = {
                        'title': titleCtrl.text.trim(),
                        'content': bodyCtrl.text.trim(),
                      };
                    }
                  });
                  await AppState.saveNotes();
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
        title: const Text('Delete note'),
        content:
        const Text('Are you sure you want to delete this note?'),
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
