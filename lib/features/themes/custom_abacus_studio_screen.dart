import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/brand_palette.dart';
import '../../core/theme/soroban_theme.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/sticker_picture.dart';
import '../rewards/rewards_album_screen.dart';
import 'abacus_studio_screen.dart';
import 'pro_hsv_color_wheel.dart';

/// Custom Abacus Studio tab feeding live edits straight into the **single
/// pinned [LiveThemeStage]** atop [ThemesScreen] so the abacus never vanishes,
/// flickers, or duplicates while swiping between tabs.
class CustomAbacusStudioView extends StatefulWidget {
  const CustomAbacusStudioView({
    super.key,
    this.onSaved,
    this.onPreviewThemeChanged,
    this.onPreviewShapeChanged,
  });

  final VoidCallback? onSaved;
  final ValueChanged<SorobanThemeData>? onPreviewThemeChanged;
  final ValueChanged<BeadShape>? onPreviewShapeChanged;

  @override
  State<CustomAbacusStudioView> createState() => _CustomAbacusStudioViewState();
}

class _CustomAbacusStudioViewState extends State<CustomAbacusStudioView> {

  late TextEditingController _nameCtrl;
  String? _editingId;
  MaterialCategory _material = MaterialCategory.wood;
  BeadShape _beadShape = BeadShape.biconical;
  bool _isDark = false;
  late Color _frameOuter;
  late Color _frameInner;
  late Color _backingTop;
  late Color _backingBottom;
  late Color _beamColor;
  late Color _unitDotColor;
  late Color _rodColor;
  late Color _heavenOff;
  late Color _earthOff;
  late Color _heavenOn;
  late Color _earthOn;
  late Color _touchColor;
  late Color _numberTextColor;
  late Color _zeroDigitColor;
  late Color _placeLabelColor;
  late Color _unitLabelColor;
  late Color _boardSurfaceColor;
  String? _stickerId;
  StickerPlacement _placement = StickerPlacement.backingCenter;
  double _opacity = 0.65;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: 'My Soroban');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_seeded) {
      _seeded = true;
      _loadFromTheme(
        AppScope.of(context).activeTheme,
        keepNew: true,
        shapeOverride: AppScope.of(context).settings.beadShape,
      );
      final s = AppScope.of(context).settings;
      _stickerId = s.activeStickerId;
      _placement = s.stickerPlacement;
      _opacity = s.stickerOpacity;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _loadFromTheme(
    SorobanThemeData t, {
    bool keepNew = false,
    BeadShape? shapeOverride,
  }) {
    _editingId = keepNew ? null : t.id;
    _nameCtrl.text = keepNew ? 'My ${t.name.split(' ').first}' : t.name;
    _material = t.materialCategory;
    _beadShape = shapeOverride ?? t.defaultBeadShape;
    _isDark = t.isDark;
    _frameOuter = t.frameOuter;
    _frameInner = t.frameInner;
    _backingTop = t.boardBackingTop;
    _backingBottom = t.boardBackingBottom;
    _beamColor = t.beamColor;
    _unitDotColor = t.unitDotColor;
    _rodColor = t.rodColor;
    _heavenOff = t.heavenBeadTop;
    _earthOff = t.earthBeadTop;
    _heavenOn = t.activeHeavenBead;
    _earthOn = t.activeEarthBead;
    _touchColor = t.touchBeadColor;
    _numberTextColor = t.effectiveNumberTextColor;
    _zeroDigitColor = t.effectiveZeroDigitColor;
    _placeLabelColor = t.effectivePlaceLabelColor;
    _unitLabelColor = t.effectiveUnitLabelColor;
    _boardSurfaceColor = t.effectiveBoardSurfaceColor;
  }

  SorobanThemeData _buildPreviewTheme() {
    final safeName = _nameCtrl.text.trim().isEmpty
        ? 'Custom Soroban'
        : _nameCtrl.text.trim();
    return SorobanThemeData(
      id: _editingId ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: safeName,
      subtitle: 'Custom Studio Design',
      materialCategory: _material,
      defaultBeadShape: _beadShape,
      customBeadShape: _beadShape,
      brightness: _isDark ? Brightness.dark : Brightness.light,
      primary: _heavenOn,
      secondary: _earthOn,
      scaffoldBg: _boardSurfaceColor,
      surfaceColor: _isDark ? const Color(0xFF1A1F28) : Colors.white,
      boardBackingTop: _backingTop,
      boardBackingBottom: _backingBottom,
      frameOuter: _frameOuter,
      frameInner: _frameInner,
      beamColor: _beamColor,
      beamHighlight: Color.lerp(_beamColor, Colors.white, 0.25)!,
      unitDotColor: _unitDotColor,
      rodColor: _rodColor,
      heavenBeadTop: _heavenOff,
      heavenBeadBottom: Color.lerp(_heavenOff, Colors.black, 0.30)!,
      earthBeadTop: _earthOff,
      earthBeadBottom: Color.lerp(_earthOff, Colors.black, 0.30)!,
      activeHeavenBead: _heavenOn,
      activeEarthBead: _earthOn,
      touchBeadColor: _touchColor,
      beadBorder: Color.lerp(_frameOuter, Colors.black, 0.25)!,
      activeGlow: _heavenOn,
      neonActiveCore: _material == MaterialCategory.glass,
      numberTextColor: _numberTextColor,
      zeroDigitColor: _zeroDigitColor,
      placeLabelColor: _placeLabelColor,
      unitLabelColor: _unitLabelColor,
      boardSurfaceColor: _boardSurfaceColor,
    );
  }

  void _notifyPreview() {
    widget.onPreviewThemeChanged?.call(_buildPreviewTheme());
    widget.onPreviewShapeChanged?.call(_beadShape);
  }

  Future<void> _pickColor(
    String title,
    Color current,
    ValueChanged<Color> onPicked,
  ) async {
    final controller = AppScope.of(context);
    final selected = await ProHsvColorWheelDialog.show(
      context,
      initialColor: current,
      initialPalette: controller.settings.customStudioPalette,
      title: title,
      onPaletteChanged: controller.updateCustomStudioPalette,
    );
    if (selected != null && mounted) {
      setState(() => onPicked(selected));
      _notifyPreview();
    }
  }

  Future<void> _saveDesign() async {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final built = _buildPreviewTheme();
    await controller.saveCustomTheme(built, activate: true);
    await controller.setBeadShape(_beadShape);
    await controller.setSticker(_stickerId);
    await controller.setStickerPlacement(_placement);
    await controller.setStickerOpacity(_opacity);
    setState(() => _editingId = built.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.studioSavedToast)),
      );
      widget.onSaved?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final saved = controller.customThemes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Launch button for Full-Screen Pro Dark Studio (NO duplicate abacus!)
        FilledButton.icon(
          key: const Key('studio_tab_open_pro_button'),
          style: FilledButton.styleFrom(
            backgroundColor: kBrandNavySurface,
            foregroundColor: kBrandTeal,
            minimumSize: const Size(double.infinity, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AbacusStudioScreen(),
            ),
          ),
          icon: const Icon(LucideIcons.layers, size: 17),
          label: Text(
            '${l10n.studioLayers} & ${l10n.studioColorWheel} (Pro Studio)',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('studio_name_field'),
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.studioDesignName,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<MaterialCategory>(
                        initialValue: _material,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.studioMaterialBase,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: MaterialCategory.wood,
                            child: Text('Wood'),
                          ),
                          DropdownMenuItem(
                            value: MaterialCategory.glass,
                            child: Text('Glass'),
                          ),
                          DropdownMenuItem(
                            value: MaterialCategory.ceramic,
                            child: Text('Ceramic'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _material = v;
                            _beadShape = v == MaterialCategory.glass
                                ? BeadShape.glassCrystal
                                : (v == MaterialCategory.ceramic
                                    ? BeadShape.modernCeramic
                                    : BeadShape.biconical);
                          });
                          _notifyPreview();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<BeadShape>(
                        initialValue: _beadShape,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.beadShape,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: BeadShape.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  localizedBeadShapeName(l10n, s),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _beadShape = v);
                            _notifyPreview();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ColorChip(
                  label: l10n.studioFrameOuter,
                  color: _frameOuter,
                  onTap: () => _pickColor(
                    l10n.studioFrameOuter,
                    _frameOuter,
                    (c) => _frameOuter = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioFrameInner,
                  color: _frameInner,
                  onTap: () => _pickColor(
                    l10n.studioFrameInner,
                    _frameInner,
                    (c) => _frameInner = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioBackingTop,
                  color: _backingTop,
                  onTap: () => _pickColor(
                    l10n.studioBackingTop,
                    _backingTop,
                    (c) => _backingTop = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioBackingBottom,
                  color: _backingBottom,
                  onTap: () => _pickColor(
                    l10n.studioBackingBottom,
                    _backingBottom,
                    (c) => _backingBottom = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioBeam,
                  color: _beamColor,
                  onTap: () => _pickColor(
                    l10n.studioBeam,
                    _beamColor,
                    (c) => _beamColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioBeamDot,
                  color: _unitDotColor,
                  onTap: () => _pickColor(
                    l10n.studioBeamDot,
                    _unitDotColor,
                    (c) => _unitDotColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioNumberText,
                  color: _numberTextColor,
                  onTap: () => _pickColor(
                    l10n.studioNumberText,
                    _numberTextColor,
                    (c) => _numberTextColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioZeroDigit,
                  color: _zeroDigitColor,
                  onTap: () => _pickColor(
                    l10n.studioZeroDigit,
                    _zeroDigitColor,
                    (c) => _zeroDigitColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioPlaceLabel,
                  color: _placeLabelColor,
                  onTap: () => _pickColor(
                    l10n.studioPlaceLabel,
                    _placeLabelColor,
                    (c) => _placeLabelColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioUnitLabel,
                  color: _unitLabelColor,
                  onTap: () => _pickColor(
                    l10n.studioUnitLabel,
                    _unitLabelColor,
                    (c) => _unitLabelColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioBoardSurface,
                  color: _boardSurfaceColor,
                  onTap: () => _pickColor(
                    l10n.studioBoardSurface,
                    _boardSurfaceColor,
                    (c) => _boardSurfaceColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioRods,
                  color: _rodColor,
                  onTap: () => _pickColor(
                    l10n.studioRods,
                    _rodColor,
                    (c) => _rodColor = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioHeavenInactive,
                  color: _heavenOff,
                  onTap: () => _pickColor(
                    l10n.studioHeavenInactive,
                    _heavenOff,
                    (c) => _heavenOff = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioEarthInactive,
                  color: _earthOff,
                  onTap: () => _pickColor(
                    l10n.studioEarthInactive,
                    _earthOff,
                    (c) => _earthOff = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioHeavenActive,
                  color: _heavenOn,
                  onTap: () => _pickColor(
                    l10n.studioHeavenActive,
                    _heavenOn,
                    (c) => _heavenOn = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioEarthActive,
                  color: _earthOn,
                  onTap: () => _pickColor(
                    l10n.studioEarthActive,
                    _earthOn,
                    (c) => _earthOn = c,
                  ),
                ),
                _ColorChip(
                  label: l10n.studioTouchHighlight,
                  color: _touchColor,
                  onTap: () => _pickColor(
                    l10n.studioTouchHighlight,
                    _touchColor,
                    (c) => _touchColor = c,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            key: const Key('studio_save_button'),
            onPressed: _saveDesign,
            icon: const Icon(LucideIcons.save, size: 18),
            label: Text(
              l10n.studioSaveDesign,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.studioSavedDesigns,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _loadFromTheme(controller.activeTheme, keepNew: true);
              }),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: Text(l10n.studioNewDesign),
            ),
          ],
        ),
        if (saved.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              l10n.studioNoDesigns,
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
            ),
          )
        else
          for (final ct in saved)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: ct.activeHeavenBead,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: ct.frameOuter,
                  ),
                ),
                title: Text(
                  ct.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  controller.activeTheme.id == ct.id ? l10n.active : ct.subtitle,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(LucideIcons.pencil, size: 18),
                      onPressed: () => setState(() => _loadFromTheme(ct)),
                    ),
                    IconButton(
                      icon: Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: cs.error,
                      ),
                      onPressed: () => controller.deleteCustomTheme(ct.id),
                    ),
                  ],
                ),
                onTap: () => controller.setTheme(ct.id),
              ),
            ),
      ],
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black26, width: 1),
        ),
      ),
      label: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
      onPressed: onTap,
    );
  }
}

/// Interactive **200 Original Stickers** gallery organized into
/// **All / Mixed** (default) + **10 clean categories** with placement, opacity
/// controls, and Rewards Album lock integration.
class StickersGalleryView extends StatefulWidget {
  const StickersGalleryView({super.key});

  @override
  State<StickersGalleryView> createState() => _StickersGalleryViewState();
}

class _StickersGalleryViewState extends State<StickersGalleryView> {
  /// `null` = All / Mixed interleaved across all 10 categories.
  StickerCategory? _category;

  IconData _categoryIcon(StickerCategory cat) =>
      StickerCatalog.metaFor(cat).icon;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final activeId = controller.settings.activeStickerId;
    final placement = controller.settings.stickerPlacement;
    final opacity = controller.settings.stickerOpacity;
    final items = _category == null
        ? kMixedStickers
        : stickersForCategory(_category!);
    final isAr = controller.settings.localeCode == 'ar';
    final cs = Theme.of(context).colorScheme;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Compact unified Sticker controls card
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.48),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<StickerPlacement>(
                              key: const Key('sticker_placement_dropdown'),
                              initialValue: placement,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.stickerPlacement,
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                              ),
                              items: StickerPlacement.values
                                  .map(
                                    (p) => DropdownMenuItem(
                                      value: p,
                                      child: Text(
                                        localizedStickerPlacementName(l10n, p),
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  controller.setStickerPlacement(v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AbacusStudioScreen(
                                  initialFocusStickers: true,
                                ),
                              ),
                            ),
                            icon: const Icon(LucideIcons.move, size: 14),
                            label: const Text(
                              'Studio',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: activeId == null &&
                                    controller.settings.placedStickers.isEmpty
                                ? null
                                : () => controller.clearPlacedStickers(),
                            child: Text(
                              l10n.stickerNone,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            LucideIcons.contrast,
                            size: 13.5,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            l10n.stickerOpacity,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Expanded(
                            child: Slider(
                              min: 0.15,
                              max: 0.95,
                              value: opacity.clamp(0.15, 0.95),
                              onChanged: controller.setStickerOpacity,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // All / Mixed + 9 Category Filter Chips with icons
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          key: const Key('gallery_cat_all'),
                          visualDensity: VisualDensity.compact,
                          showCheckmark: false,
                          avatar: Icon(
                            LucideIcons.sparkles,
                            size: 13.5,
                            color: _category == null
                                ? cs.primary
                                : cs.onSurfaceVariant,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          label: Text(
                            l10n.stickerCatAll,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _category == null ? cs.primary : null,
                            ),
                          ),
                          selected: _category == null,
                          onSelected: (_) => setState(() => _category = null),
                        ),
                      ),
                      ...StickerCategory.values.map((cat) {
                        final isSel = _category == cat;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: ChoiceChip(
                            key: Key('gallery_cat_${cat.name}'),
                            visualDensity: VisualDensity.compact,
                            showCheckmark: false,
                            avatar: Icon(
                              _categoryIcon(cat),
                              size: 13.5,
                              color: isSel ? cs.primary : cs.onSurfaceVariant,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                            label: Text(
                              localizedStickerCategoryName(l10n, cat),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isSel ? cs.primary : null,
                              ),
                            ),
                            selected: isSel,
                            onSelected: (_) => setState(() => _category = cat),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 112,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.92,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final st = items[index];
                final unlocked = controller.isStickerUnlocked(st.id);
                final selected = unlocked && st.id == activeId;
                return InkWell(
                  key: Key('sticker_card_${st.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    if (!unlocked) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr
                                ? 'اجمعها من التدريبات'
                                : 'Earn from practice',
                          ),
                          action: SnackBarAction(
                            label: isAr ? 'الألبوم' : 'Album',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const RewardsAlbumScreen(),
                              ),
                            ),
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                      return;
                    }
                    controller.feedback.playBeadUp();
                    controller.addPlacedSticker(
                      PlacedSticker(
                        instanceId: 'ps_${DateTime.now().microsecondsSinceEpoch}',
                        stickerId: st.id,
                        x: (0.28 +
                                ((controller.settings.placedStickers.length % 4) *
                                    0.15))
                            .clamp(0.15, 0.85),
                        y: (0.34 +
                                ((controller.settings.placedStickers.length % 2) *
                                    0.32))
                            .clamp(0.20, 0.80),
                        scale: 1.0,
                        opacity: opacity.clamp(0.35, 1.0),
                      ),
                    );
                    controller.setSticker(st.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: selected
                          ? cs.primary.withValues(alpha: 0.14)
                          : (unlocked
                              ? cs.surface
                              : cs.surfaceContainerHighest
                                  .withValues(alpha: 0.45)),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? cs.primary : cs.outlineVariant,
                        width: selected ? 2 : 0.9,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: unlocked
                              ? StickerPicture(
                                  sticker: st,
                                  fit: BoxFit.contain,
                                )
                              : Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Opacity(
                                      opacity: 0.35,
                                      child: ColorFiltered(
                                        colorFilter: const ColorFilter.mode(
                                          Color(0xFF0F172A),
                                          BlendMode.srcIn,
                                        ),
                                        child: StickerPicture(
                                          sticker: st,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      LucideIcons.lock,
                                      size: 18,
                                      color: Colors.white70,
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          unlocked
                              ? (isAr ? st.nameAr : st.nameEn)
                              : (isAr
                                  ? 'اجمعها من التدريبات'
                                  : 'Earn from practice'),
                          style: TextStyle(
                            fontSize: unlocked ? 10 : 8.5,
                            fontWeight: FontWeight.w700,
                            color: unlocked ? null : cs.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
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
