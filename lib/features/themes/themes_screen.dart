import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/theme/soroban_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import 'abacus_studio_screen.dart';
import 'custom_abacus_studio_screen.dart';
import 'live_theme_stage.dart';
import 'theme_preview_card.dart';

/// Upgraded 5-Tab Themes Gallery with sleek modern capsule pill tabs:
/// **Wood (10)** • **Glass (10)** • **Ceramic (10)** • **Stickers (450)** • **Custom Studio**
class ThemesScreen extends StatefulWidget {
  const ThemesScreen({super.key, this.initialTabIndex = 0});

  /// `0` = Wood, `1` = Glass, `2` = Ceramic, `3` = Stickers, `4` = Studio.
  final int initialTabIndex;

  @override
  State<ThemesScreen> createState() => _ThemesScreenState();
}

class _ThemesScreenState extends State<ThemesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  SorobanThemeData? _studioPreviewTheme;
  BeadShape? _studioPreviewShape;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
    _tabController.addListener(() {
      if (!mounted) return;
      if (_tabController.index != 4 &&
          (_studioPreviewTheme != null || _studioPreviewShape != null)) {
        _studioPreviewTheme = null;
        _studioPreviewShape = null;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget _pillTab({
    required Key key,
    required IconData icon,
    required String label,
  }) {
    return Tab(
      key: key,
      height: 36,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15.5),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final activeTheme = controller.activeTheme;
    final activeShape = controller.settings.beadShape;
    final isStudioTab = _tabController.index == 4;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.themes,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          FilledButton.tonalIcon(
            key: const Key('open_full_studio_button'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AbacusStudioScreen(),
              ),
            ),
            icon: const Icon(LucideIcons.wandSparkles, size: 15),
            label: Text(
              l10n.sectionStudio.split(' ').first,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: AdaptivePageContainer(
        maxWidth: 860,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Keep ONE single pinned LiveThemeStage across ALL 5 tabs so the
            // abacus never disappears, flickers, or duplicates while swiping.
            final pinStage = constraints.maxHeight >= 460;
            final stageTheme =
                (isStudioTab ? _studioPreviewTheme : null) ?? activeTheme;
            final stageShape =
                (isStudioTab ? _studioPreviewShape : null) ?? activeShape;
            final stageWidget = LiveThemeStage(
              theme: stageTheme,
              beadShape: stageShape,
              hintText: l10n.livePreviewHint,
              onBeadMovedDirection: (towardBeam) => towardBeam
                  ? controller.feedback.playBeadUp()
                  : controller.feedback.playBeadDown(),
            );

            final capsuleTabBar = Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  splashBorderRadius: BorderRadius.circular(12),
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: cs.primary.withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  labelColor: cs.onPrimary,
                  unselectedLabelColor: cs.onSurfaceVariant,
                  labelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 14),
                  tabs: [
                    _pillTab(
                      key: const Key('tab_wood'),
                      icon: LucideIcons.trees,
                      label: l10n.sectionWood10,
                    ),
                    _pillTab(
                      key: const Key('tab_glass'),
                      icon: LucideIcons.gem,
                      label: l10n.sectionGlass10,
                    ),
                    _pillTab(
                      key: const Key('tab_ceramic'),
                      icon: LucideIcons.circleDot,
                      label: l10n.sectionCeramic10,
                    ),
                    _pillTab(
                      key: const Key('tab_stickers'),
                      icon: LucideIcons.sparkles,
                      label: l10n.sectionStickers,
                    ),
                    _pillTab(
                      key: const Key('tab_studio'),
                      icon: LucideIcons.paintbrush,
                      label: l10n.sectionStudio,
                    ),
                  ],
                ),
              ),
            );

            return Column(
              children: [
                capsuleTabBar,
                if (pinStage) stageWidget,
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _MaterialSectionView(
                        category: MaterialCategory.wood,
                        activeId: activeTheme.id,
                        activeShape: activeShape,
                        showWoodShapes: true,
                        headerStage: pinStage ? null : stageWidget,
                      ),
                      _MaterialSectionView(
                        category: MaterialCategory.glass,
                        activeId: activeTheme.id,
                        activeShape: BeadShape.glassCrystal,
                        showWoodShapes: false,
                        headerStage: pinStage ? null : stageWidget,
                      ),
                      _MaterialSectionView(
                        category: MaterialCategory.ceramic,
                        activeId: activeTheme.id,
                        activeShape: BeadShape.modernCeramic,
                        showWoodShapes: false,
                        headerStage: pinStage ? null : stageWidget,
                      ),
                      const StickersGalleryView(),
                      CustomAbacusStudioView(
                        onPreviewThemeChanged: (t) {
                          if (!mounted) return;
                          setState(() => _studioPreviewTheme = t);
                        },
                        onPreviewShapeChanged: (s) {
                          if (!mounted) return;
                          setState(() => _studioPreviewShape = s);
                        },
                        onSaved: () {
                          if (!mounted) return;
                          setState(() {
                            _studioPreviewTheme = null;
                            _studioPreviewShape = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MaterialSectionView extends StatelessWidget {
  const _MaterialSectionView({
    required this.category,
    required this.activeId,
    required this.activeShape,
    required this.showWoodShapes,
    this.headerStage,
  });

  final MaterialCategory category;
  final String activeId;
  final BeadShape activeShape;
  final bool showWoodShapes;
  final Widget? headerStage;

  static final SorobanBoard _sampleBoard = SorobanBoard.fromInt(
    kUnifiedPreviewBoardValue,
    rodCount: kUnifiedPreviewRodCount,
  );

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final items = themesForCategory(category);
    final rm = ResponsiveMetrics.of(context);

    return CustomScrollView(
      slivers: [
        if (headerStage != null) SliverToBoxAdapter(child: headerStage!),
        if (showWoodShapes)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              6,
              rm.horizontalPadding,
              4,
            ),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.shapes,
                          size: 14,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.beadShape,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        BeadShape.biconical,
                        BeadShape.roundedWood,
                        BeadShape.kidsMontessori,
                      ].map((shape) {
                        final selected = activeShape == shape;
                        return ChoiceChip(
                          key: Key('bead_shape_${shape.name}'),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          selectedColor: cs.primary.withValues(alpha: 0.16),
                          side: BorderSide(
                            color: selected
                                ? cs.primary
                                : cs.outlineVariant.withValues(alpha: 0.55),
                          ),
                          label: Text(
                            localizedBeadShapeName(l10n, shape),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected ? cs.primary : cs.onSurface,
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) {
                            controller.feedback.playBeadUp();
                            controller.setBeadShape(shape);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            8,
            rm.horizontalPadding,
            24,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: rm.themeGridColumns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: (212.0 * rm.textScale.clamp(1.0, 1.15)),
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = items[index];
                final selected = item.id == activeId;
                final previewShape = category == MaterialCategory.glass
                    ? BeadShape.glassCrystal
                    : category == MaterialCategory.ceramic
                        ? BeadShape.modernCeramic
                        : (item.kidsEarthPalette != null
                            ? BeadShape.kidsMontessori
                            : (activeShape == BeadShape.glassCrystal ||
                                    activeShape == BeadShape.modernCeramic
                                ? item.defaultBeadShape
                                : activeShape));

                return ThemePreviewCard(
                  key: Key('theme_card_${item.id}'),
                  item: item,
                  previewShape: previewShape,
                  sampleBoard: _sampleBoard,
                  selected: selected,
                  activeLabel: l10n.active,
                  applyLabel: l10n.apply,
                  onSelect: () {
                    controller.feedback.playBeadUp();
                    controller.setTheme(item.id);
                  },
                );
              },
              childCount: items.length,
            ),
          ),
        ),
      ],
    );
  }
}
