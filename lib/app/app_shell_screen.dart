import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/exam_studio/exam_studio_hub_screen.dart';
import '../features/flash_anzan/flash_setup_screen.dart';
import '../features/home/main_menu_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/responsive.dart';

/// Guarded horizontal page physics requiring a deliberate swipe (higher fling
/// velocity & drag threshold) so slight wobbles during vertical scrolling never
/// accidentally jump tabs.
class _GuardedTabPagePhysics extends PageScrollPhysics {
  const _GuardedTabPagePhysics({super.parent});

  @override
  _GuardedTabPagePhysics applyTo(ScrollPhysics? ancestor) =>
      _GuardedTabPagePhysics(parent: buildParent(ancestor));

  @override
  double get minFlingVelocity => 520.0;

  @override
  double get dragStartDistanceMotionThreshold => 28.0;

  @override
  SpringDescription get spring =>
      const SpringDescription(mass: 1.0, stiffness: 320.0, damping: 32.0);
}

class _KeepAliveTab extends StatefulWidget {
  const _KeepAliveTab({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Root 4-tab shell hosting Home, Flash Anzan, Exam Studio, and Settings
/// inside a smooth guarded [PageView] with synchronized bottom bar, tab
/// history, and Home-only exit confirmation dialog.
class AppShellScreen extends StatefulWidget {
  const AppShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  static const int _maxTabHistory = 20;

  late int _currentIndex;
  late final PageController _pageController;
  final List<int> _tabHistory = [];
  bool _animatingFromCode = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _pushHistory(int previous) {
    if (_tabHistory.isNotEmpty && _tabHistory.last == previous) return;
    _tabHistory.add(previous);
    if (_tabHistory.length > _maxTabHistory) {
      _tabHistory.removeAt(0);
    }
  }

  void _selectTab(int idx) {
    if (idx == _currentIndex) return;
    _pushHistory(_currentIndex);
    setState(() => _currentIndex = idx);
    _animatingFromCode = true;
    _pageController
        .animateToPage(
          idx,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() => _animatingFromCode = false);
  }

  void _onPageChanged(int idx) {
    if (_animatingFromCode || idx == _currentIndex) return;
    _pushHistory(_currentIndex);
    setState(() => _currentIndex = idx);
  }

  Future<void> _handleRootBack() async {
    if (_tabHistory.isNotEmpty) {
      final prev = _tabHistory.removeLast();
      setState(() => _currentIndex = prev);
      _animatingFromCode = true;
      await _pageController.animateToPage(
        prev,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      _animatingFromCode = false;
      return;
    }
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      _animatingFromCode = true;
      await _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      _animatingFromCode = false;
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
    final rm = ResponsiveMetrics.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleRootBack();
        }
      },
      child: Scaffold(
        body: PageView(
          key: const Key('root_tab_pageview'),
          controller: _pageController,
          physics: const _GuardedTabPagePhysics(),
          onPageChanged: _onPageChanged,
          children: const [
            _KeepAliveTab(child: MainMenuScreen(isTab: true)),
            _KeepAliveTab(child: FlashSetupScreen(isTab: true)),
            _KeepAliveTab(child: ExamStudioHubScreen(isTab: true)),
            _KeepAliveTab(child: SettingsScreen(isTab: true)),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _selectTab,
          backgroundColor: cs.surface,
          elevation: 2,
          height: rm.navBarHeight,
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
              key: const Key('bottom_nav_exams'),
              icon: const Icon(LucideIcons.fileSpreadsheet),
              selectedIcon: const Icon(LucideIcons.fileSpreadsheet),
              label: l10n.navExams,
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
