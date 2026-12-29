import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/achievements/achievements_screen.dart';
import '../features/flash_anzan/flash_setup_screen.dart';
import '../features/home/main_menu_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';

/// Root 4-tab shell hosting Home, Flash Anzan, Badges, and Settings
/// inside an [IndexedStack] so tab state persists without rebuild jitter.
class AppShellScreen extends StatefulWidget {
  const AppShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          MainMenuScreen(isTab: true),
          FlashSetupScreen(isTab: true),
          AchievementsScreen(isTab: true),
          SettingsScreen(isTab: true),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          if (idx == _currentIndex) return;
          setState(() => _currentIndex = idx);
        },
        backgroundColor: cs.surface,
        elevation: 2,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            key: const Key('bottom_nav_home'),
            icon: const Icon(LucideIcons.house),
            selectedIcon: const Icon(LucideIcons.house),
            label: l10n.navHome,
          ),
          NavigationDestination(
            key: const Key('bottom_nav_flash'),
            icon: const Icon(LucideIcons.zap),
            selectedIcon: const Icon(LucideIcons.zap),
            label: l10n.navFlash,
          ),
          NavigationDestination(
            key: const Key('bottom_nav_badges'),
            icon: const Icon(LucideIcons.award),
            selectedIcon: const Icon(LucideIcons.award),
            label: l10n.navBadges,
          ),
          NavigationDestination(
            key: const Key('bottom_nav_settings'),
            icon: const Icon(LucideIcons.settings),
            selectedIcon: const Icon(LucideIcons.settings),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
