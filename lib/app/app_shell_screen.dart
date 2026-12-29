import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/achievements/achievements_screen.dart';
import '../features/flash_anzan/flash_setup_screen.dart';
import '../features/home/main_menu_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';

/// Root 4-tab shell hosting Home, Flash Anzan, Badges, and Settings
/// inside an [IndexedStack] with centralized tab history and Home-only exit
/// confirmation dialog.
class AppShellScreen extends StatefulWidget {
  const AppShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  static const int _maxTabHistory = 20;

  late int _currentIndex;
  final List<int> _tabHistory = [];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
  }

  void _selectTab(int idx) {
    if (idx == _currentIndex) return;
    setState(() {
      _tabHistory.add(_currentIndex);
      if (_tabHistory.length > _maxTabHistory) {
        _tabHistory.removeAt(0);
      }
      _currentIndex = idx;
    });
  }

  Future<void> _handleRootBack() async {
    if (_tabHistory.isNotEmpty) {
      setState(() => _currentIndex = _tabHistory.removeLast());
      return;
    }
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('exit_confirm_dialog'),
        title: Text(l10n.exitDialogTitle),
        content: Text(l10n.exitDialogBody),
        actions: [
          TextButton(
            key: const Key('exit_cancel_button'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('exit_confirm_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.exitAppAction),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleRootBack();
        }
      },
      child: Scaffold(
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
          onDestinationSelected: _selectTab,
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
      ),
    );
  }
}
