import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../theme/colors.dart';
import '../widgets/empty_state.dart';

class CardsScreen extends StatefulWidget {
  final VoidCallback? onLock;

  const CardsScreen({super.key, this.onLock});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  List<Map<String, dynamic>> get _filteredCards {
    if (_query.isEmpty) return AppState.cards;
    return AppState.cards.where((card) {
      final bank = card['bank'].toString().toLowerCase();
      final holder = card['holder'].toString().toLowerCase();
      return bank.contains(_query) || holder.contains(_query);
    }).toList();
  }

  static String maskCardNumber(String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return '**** **** **** ****';
    return '**** **** **** ${digits.substring(digits.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredCards;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Cards'),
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
                hintText: 'Search cards...',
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
        onPressed: _addCard,
        child: const Icon(Icons.add_rounded),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: list.isEmpty
            ? EmptyState(
          icon: Icons.credit_card_rounded,
          title: 'No cards yet',
          subtitle: 'Add your first card with +',
        )
            : ListView.builder(
          padding: const EdgeInsets.only(bottom: 120),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final card = list[i];

            return Dismissible(
              key: ValueKey(card),
              direction: DismissDirection.horizontal,

              // 👉 Swipe Right (Edit)
              background: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.only(left: 24),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),

              // 👈 Swipe Left (Delete)
              secondaryBackground: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.only(right: 24),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.delete_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),

              confirmDismiss: (direction) async {
                if (direction == DismissDirection.startToEnd) {
                  _editCard(card, i);
                  return false; // 👈 متتحذفش
                } else {
                  return await _confirmDelete();
                }
              },

              onDismissed: (_) async {
                setState(() {
                  AppState.cards.removeAt(i);
                });
                await AppState.saveCards();
              },

              child: _visaCard(card),
            );
          },
        ),
      ),
    );
  }

  // ================= VISA CARD UI =================
  Widget _visaCard(Map<String, dynamic> card) {
    return Container(
      height: 180,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4361EE),
            Color(0xFF3A0CA3),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Align(
            alignment: Alignment.topRight,
            child: Text(
              'VISA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Spacer(),
          Text(
            maskCardNumber(card['number']),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            card['holder'],
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  // ================= ADD CARD =================
  void _addCard() {
    _openCardEditor();
  }

  // ================= EDIT CARD =================
  void _editCard(Map<String, dynamic> card, int index) {
    _openCardEditor(card: card, index: index);
  }

  void _openCardEditor({Map<String, dynamic>? card, int? index}) {
    final bankCtrl =
    TextEditingController(text: card?['bank'] ?? '');
    final numberCtrl =
    TextEditingController(text: card?['number'] ?? '');
    final holderCtrl =
    TextEditingController(text: card?['holder'] ?? '');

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
                card == null ? 'New Card' : 'Edit Card',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: bankCtrl,
                decoration:
                const InputDecoration(hintText: 'Bank name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: numberCtrl,
                keyboardType: TextInputType.number,
                decoration:
                const InputDecoration(hintText: 'Card number'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: holderCtrl,
                decoration:
                const InputDecoration(hintText: 'Card holder'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  setState(() {
                    if (index == null) {
                      AppState.cards.add({
                        'bank': bankCtrl.text.trim(),
                        'number': numberCtrl.text.trim(),
                        'holder': holderCtrl.text.trim(),
                      });
                    } else {
                      AppState.cards[index] = {
                        'bank': bankCtrl.text.trim(),
                        'number': numberCtrl.text.trim(),
                        'holder': holderCtrl.text.trim(),
                      };
                    }
                  });
                  await AppState.saveCards();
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

  // ================= CONFIRM DELETE =================
  Future<bool> _confirmDelete() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete card'),
        content:
        const Text('Are you sure you want to delete this card?'),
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
