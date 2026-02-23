import 'package:flutter/material.dart';

import '../auth/login_screen.dart';
import '../theme/colors.dart';
import '../vault/passwords_screen.dart';
import '../vault/cards_screen.dart';
import '../vault/notes_screen.dart';
import '../vault/data_vault_screen.dart';
import 'settings_screen.dart';

import '../core/auth_guard.dart';
import '../core/app_state.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  int index = 0;

  List<Widget> get screens => [
    PasswordsScreen(onLock: _lockNow),
    CardsScreen(onLock: _lockNow),
    NotesScreen(onLock: _lockNow),
    DataVaultScreen(onLock: _lockNow),
    SettingsScreen(onLock: _lockNow),
  ];

  static const _navItems = [
    (icon: Icons.key_rounded, label: 'Passwords'),
    (icon: Icons.credit_card_rounded, label: 'Cards'),
    (icon: Icons.note_rounded, label: 'Notes'),
    (icon: Icons.folder_rounded, label: 'Data'),
    (icon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      AuthGuard.lock();
    }
    if (state == AppLifecycleState.resumed &&
        !AuthGuard.unlocked &&
        mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  void _lockNow() {
    AuthGuard.lock();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgGradientStart, bgColor],
          ),
        ),
        child: Column(
          children: [
            const _WelcomeHeader(), // ✅ بدون subtitle
            Expanded(
              child: IndexedStack(
                index: index,
                children: screens,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: surfaceElevated.withValues(alpha: 0.95),
          border: const Border(
            top: BorderSide(color: cardBorder, width: 1),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(
                _navItems.length,
                    (i) => _NavItem(
                  icon: _navItems[i].icon,
                  label: _navItems[i].label,
                  selected: index == i,
                  onTap: () => setState(() => index = i),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();

  @override
  Widget build(BuildContext context) {
    final name = AppState.userFullName?.trim();
    final greeting = name != null && name.isNotEmpty
        ? 'Welcome back, $name'
        : 'Welcome back';

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Text(
          greeting,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: textLight,
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: selected
                ? primary.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 24,
                color: selected ? primary : textMuted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                  selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? primary : textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
