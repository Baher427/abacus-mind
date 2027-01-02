import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/soroban_theme.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/sticker_picture.dart';
import '../board/soroban_widget.dart';
import '../rewards/rewards_album_screen.dart';
import 'live_theme_stage.dart';
import 'pro_hsv_color_wheel.dart';

enum _StudioTool { color, beads, stickers, transform }

class _StudioSnapshot {
  const _StudioSnapshot({
    required this.material,
    required this.beadShape,
    required this.isDark,
    required this.frameOuter,
    required this.frameInner,
    required this.backingTop,
    required this.backingBottom,
    required this.beamColor,
    required this.unitDotColor,
    required this.rodColor,
    required this.heavenOff,
    required this.earthOff,
    required this.heavenOn,
    required this.earthOn,
    required this.touchColor,
    required this.numberTextColor,
    required this.zeroDigitColor,
    required this.placeLabelColor,
    required this.unitLabelColor,
    required this.boardSurfaceColor,
    required this.stickers,
  });

  final MaterialCategory material;
  final BeadShape beadShape;
  final bool isDark;
  final Color frameOuter;
  final Color frameInner;
  final Color backingTop;
  final Color backingBottom;
  final Color beamColor;
  final Color unitDotColor;
  final Color rodColor;
  final Color heavenOff;
  final Color earthOff;
  final Color heavenOn;
  final Color earthOn;
  final Color touchColor;
  final Color numberTextColor;
  final Color zeroDigitColor;
  final Color placeLabelColor;
  final Color unitLabelColor;
  final Color boardSurfaceColor;
  final List<PlacedSticker> stickers;
}

/// **Pro Dark Abacus & Sticker Studio** modeled after professional layered
/// creative editors (ibisPaint / Procreate style):
/// - `#111318` dark workspace, `#1B1E24` floating panels, `#2DD4BF` active teal
/// - Real **Undo / Redo** history stack
/// - **Layers panel** with `+` add, **Eye visibility toggle**, reorder, delete
/// - **Unified live 7-rod preview** (`2026`, `compact: true`) + draggable 3D stickers
/// - **Pro HSV Hue Ring + Rotated SV Diamond** + RGB/HEX + 20-slot persistent palette
/// - **450 Free-Form Kid-Safe Stickers** (`All / Mixed` default + 9 categories)
/// - Flexible **Portrait & Landscape** support with a 1-tap orientation toggle
class AbacusStudioScreen extends StatefulWidget {
  const AbacusStudioScreen({
    super.key,
    this.editingTheme,
    this.initialFocusStickers = false,
    this.openStickersTabOnStart = false,
  });

  final SorobanThemeData? editingTheme;
  final bool initialFocusStickers;
  final bool openStickersTabOnStart;

  @override
  State<AbacusStudioScreen> createState() => _AbacusStudioScreenState();
}

class _AbacusStudioScreenState extends State<AbacusStudioScreen> {
  static const _bg = kBrandNavy;
  static const _panel = kBrandNavySurface;
  static const _surface = kBrandNavyElevated;
  static const _border = kBrandNavyOutline;
  static const _accent = kBrandTeal;

  static final SorobanBoard _unifiedBoard = SorobanBoard.fromInt(
    kUnifiedPreviewBoardValue,
    rodCount: kUnifiedPreviewRodCount,
  );

  late TextEditingController _nameCtrl;
  String? _editingId;
  _StudioTool _activeTool = _StudioTool.color;
  String _selectedSlot = 'heavenOn';

  late MaterialCategory _material;
  late BeadShape _beadShape;
  late bool _isDark;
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

  List<PlacedSticker> _stickers = [];
  String? _selectedInstanceId;
  bool _seeded = false;
  bool _isDirty = false;
  bool? _forcedLandscape;

  final List<_StudioSnapshot> _undoStack = [];
  final List<_StudioSnapshot> _redoStack = [];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: 'My Soroban');
    if (widget.openStickersTabOnStart) {
      _activeTool = _StudioTool.stickers;
    } else if (widget.initialFocusStickers) {
      _activeTool = _StudioTool.transform;
    }
    // Unlock both Portrait and Landscape inside Studio so users can design comfortably either way.
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _toggleOrientation(bool currentlyLandscape) {
    final nextLandscape = !currentlyLandscape;
    setState(() => _forcedLandscape = nextLandscape);
    SystemChrome.setPreferredOrientations(
      nextLandscape
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_seeded) {
      _seeded = true;
      final controller = AppScope.of(context);
      final src = widget.editingTheme ?? controller.activeTheme;
      _editingId = widget.editingTheme?.id;
      _nameCtrl.text =
          widget.editingTheme != null ? src.name : 'My ${src.name.split(' ').first}';
      _material = src.materialCategory;
      // Preserve exact unified preview bead shape from settings!
      _beadShape = widget.editingTheme?.defaultBeadShape ??
          controller.settings.beadShape;
      _isDark = src.isDark;
      _frameOuter = src.frameOuter;
      _frameInner = src.frameInner;
      _backingTop = src.boardBackingTop;
      _backingBottom = src.boardBackingBottom;
      _beamColor = src.beamColor;
      _unitDotColor = src.unitDotColor;
      _rodColor = src.rodColor;
      _heavenOff = src.heavenBeadTop;
      _earthOff = src.earthBeadTop;
      _heavenOn = src.activeHeavenBead;
      _earthOn = src.activeEarthBead;
      _touchColor = src.touchBeadColor;
      _numberTextColor = src.effectiveNumberTextColor;
      _zeroDigitColor = src.effectiveZeroDigitColor;
      _placeLabelColor = src.effectivePlaceLabelColor;
      _unitLabelColor = src.effectiveUnitLabelColor;
      _boardSurfaceColor = src.effectiveBoardSurfaceColor;
      _stickers = List<PlacedSticker>.from(controller.settings.placedStickers);
      if (_stickers.isNotEmpty) {
        _selectedInstanceId = _stickers.last.instanceId;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    if (!LandscapeGuard.hasActiveGuard) {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
    }
    super.dispose();
  }

  _StudioSnapshot _captureSnapshot() => _StudioSnapshot(
        material: _material,
        beadShape: _beadShape,
        isDark: _isDark,
        frameOuter: _frameOuter,
        frameInner: _frameInner,
        backingTop: _backingTop,
        backingBottom: _backingBottom,
        beamColor: _beamColor,
        unitDotColor: _unitDotColor,
        rodColor: _rodColor,
        heavenOff: _heavenOff,
        earthOff: _earthOff,
        heavenOn: _heavenOn,
        earthOn: _earthOn,
        touchColor: _touchColor,
        numberTextColor: _numberTextColor,
        zeroDigitColor: _zeroDigitColor,
        placeLabelColor: _placeLabelColor,
        unitLabelColor: _unitLabelColor,
        boardSurfaceColor: _boardSurfaceColor,
        stickers: List<PlacedSticker>.from(_stickers),
      );

  void _restoreSnapshot(_StudioSnapshot s) {
    setState(() {
      _material = s.material;
      _beadShape = s.beadShape;
      _isDark = s.isDark;
      _frameOuter = s.frameOuter;
      _frameInner = s.frameInner;
      _backingTop = s.backingTop;
      _backingBottom = s.backingBottom;
      _beamColor = s.beamColor;
      _unitDotColor = s.unitDotColor;
      _rodColor = s.rodColor;
      _heavenOff = s.heavenOff;
      _earthOff = s.earthOff;
      _heavenOn = s.heavenOn;
      _earthOn = s.earthOn;
      _touchColor = s.touchColor;
      _numberTextColor = s.numberTextColor;
      _zeroDigitColor = s.zeroDigitColor;
      _placeLabelColor = s.placeLabelColor;
      _unitLabelColor = s.unitLabelColor;
      _boardSurfaceColor = s.boardSurfaceColor;
      _stickers = List<PlacedSticker>.from(s.stickers);
      if (_selectedInstanceId == null ||
          !_stickers.any((e) => e.instanceId == _selectedInstanceId)) {
        _selectedInstanceId = _stickers.isNotEmpty ? _stickers.last.instanceId : null;
      }
    });
  }

  void _recordHistory() {
    _undoStack.add(_captureSnapshot());
    if (_undoStack.length > 35) _undoStack.removeAt(0);
    _redoStack.clear();
    _isDirty = true;
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_captureSnapshot());
    final prev = _undoStack.removeLast();
    _restoreSnapshot(prev);
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_captureSnapshot());
    final next = _redoStack.removeLast();
    _restoreSnapshot(next);
  }

  Color _colorForSlot(String slot) => switch (slot) {
        'heavenOn' => _heavenOn,
        'heavenOff' => _heavenOff,
        'earthOn' => _earthOn,
        'earthOff' => _earthOff,
        'touch' => _touchColor,
        'backingTop' => _backingTop,
        'backingBottom' => _backingBottom,
        'frameOuter' => _frameOuter,
        'frameInner' => _frameInner,
        'beam' => _beamColor,
        'unitDot' => _unitDotColor,
        'numberText' => _numberTextColor,
        'zeroDigit' => _zeroDigitColor,
        'placeLabel' => _placeLabelColor,
        'unitLabel' => _unitLabelColor,
        'boardSurface' => _boardSurfaceColor,
        _ => _rodColor,
      };

  void _setSlotColor(String slot, Color c, {bool record = true}) {
    if (record) _recordHistory();
    setState(() {
      switch (slot) {
        case 'heavenOn':
          _heavenOn = c;
        case 'heavenOff':
          _heavenOff = c;
        case 'earthOn':
          _earthOn = c;
        case 'earthOff':
          _earthOff = c;
        case 'touch':
          _touchColor = c;
        case 'backingTop':
          _backingTop = c;
        case 'backingBottom':
          _backingBottom = c;
        case 'frameOuter':
          _frameOuter = c;
        case 'frameInner':
          _frameInner = c;
        case 'beam':
          _beamColor = c;
        case 'unitDot':
          _unitDotColor = c;
        case 'numberText':
          _numberTextColor = c;
        case 'zeroDigit':
          _zeroDigitColor = c;
        case 'placeLabel':
          _placeLabelColor = c;
        case 'unitLabel':
          _unitLabelColor = c;
        case 'boardSurface':
          _boardSurfaceColor = c;
        default:
          _rodColor = c;
      }
    });
  }

  SorobanThemeData _buildPreviewTheme() {
    final safeName = _nameCtrl.text.trim().isEmpty
        ? 'Custom Soroban'
        : _nameCtrl.text.trim();
    return SorobanThemeData(
      id: _editingId ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: safeName,
      subtitle: 'Pro Studio Design',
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
      beamHighlight: Color.lerp(_beamColor, Colors.white, 0.28)!,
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

  PlacedSticker? get _selectedSticker {
    if (_selectedInstanceId == null) return null;
    for (final s in _stickers) {
      if (s.instanceId == _selectedInstanceId) return s;
    }
    return null;
  }

  void _updateSelected(PlacedSticker next, {bool record = false}) {
    if (record) _recordHistory();
    setState(() {
      _stickers = [
        for (final s in _stickers)
          if (s.instanceId == next.instanceId) next else s,
      ];
    });
  }

  Future<void> _openProWheel(String title) async {
    final controller = AppScope.of(context);
    final picked = await ProHsvColorWheelDialog.show(
      context,
      initialColor: _colorForSlot(_selectedSlot),
      initialPalette: controller.settings.customStudioPalette,
      title: title,
      onPaletteChanged: controller.updateCustomStudioPalette,
    );
    if (picked != null && mounted) {
      _setSlotColor(_selectedSlot, picked);
    }
  }

  Future<void> _openStickerPicker({bool replaceSelected = false}) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = AppScope.of(context);
    final isAr = controller.settings.localeCode == 'ar';
    StickerCategory? selectedCat; // null = All / Mixed (200)

    final picked = await showModalBottomSheet<SorobanSticker>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final items = selectedCat == null
              ? kMixedStickers
              : stickersForCategory(selectedCat!);
          return SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.78,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.sparkles, color: _accent, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.sectionStickers,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.x, color: Colors.white70),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: const Key('picker_cat_all'),
                          visualDensity: VisualDensity.compact,
                          selectedColor: _accent.withValues(alpha: 0.25),
                          backgroundColor: _surface,
                          labelStyle: TextStyle(
                            color: selectedCat == null ? _accent : Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                          label: Text(l10n.stickerCatAll),
                          selected: selectedCat == null,
                          onSelected: (_) =>
                              setSheetState(() => selectedCat = null),
                        ),
                      ),
                      ...StickerCategory.values.map((c) {
                        final isSel = selectedCat == c;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('picker_cat_${c.name}'),
                            visualDensity: VisualDensity.compact,
                            selectedColor: _accent.withValues(alpha: 0.25),
                            backgroundColor: _surface,
                            labelStyle: TextStyle(
                              color: isSel ? _accent : Colors.white70,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                            label: Text(localizedStickerCategoryName(l10n, c)),
                            selected: isSel,
                            onSelected: (_) =>
                                setSheetState(() => selectedCat = c),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 108,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.90,
                    ),
                    itemCount: items.length,
                    itemBuilder: (ctx, i) {
                      final st = items[i];
                      final unlocked = controller.isStickerUnlocked(st.id);
                      return InkWell(
                        key: Key('picker_sticker_${st.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          if (!unlocked) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr
                                      ? 'اجمعها من التدريبات'
                                      : 'Earn from practice',
                                ),
                                action: SnackBarAction(
                                  label: isAr ? 'الألبوم' : 'Album',
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const RewardsAlbumScreen(),
                                      ),
                                    );
                                  },
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          Navigator.of(ctx).pop(st);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? _surface
                                : _bg.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: unlocked
                                  ? _border
                                  : _border.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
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
                                              colorFilter:
                                                  const ColorFilter.mode(
                                                Color(0xFF0A0F1A),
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
                              Text(
                                unlocked
                                    ? (isAr ? st.nameAr : st.nameEn)
                                    : (isAr
                                        ? 'اجمعها من التدريبات'
                                        : 'Earn from practice'),
                                style: TextStyle(
                                  color: unlocked
                                      ? Colors.white
                                      : Colors.white54,
                                  fontSize: unlocked ? 10 : 8.5,
                                  fontWeight: FontWeight.w600,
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
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (picked == null || !mounted) return;
    _recordHistory();
    setState(() {
      if (replaceSelected && _selectedSticker != null) {
        final cur = _selectedSticker!;
        _updateSelected(cur.copyWith(stickerId: picked.id));
      } else {
        final id = 'ps_${DateTime.now().microsecondsSinceEpoch}';
        final offset = (_stickers.length % 5) * 0.12;
        final item = PlacedSticker(
          instanceId: id,
          stickerId: picked.id,
          x: (0.24 + offset).clamp(0.15, 0.85),
          y: _stickers.length.isEven ? 0.36 : 0.64,
          scale: 1.0,
          opacity: 0.94,
          visible: true,
        );
        _stickers = [..._stickers, item];
        _selectedInstanceId = id;
        _activeTool = _StudioTool.transform;
      }
    });
  }

  Future<void> _saveDesign() async {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final built = _buildPreviewTheme();
    await controller.saveCustomTheme(built, activate: true);
    await controller.setBeadShape(_beadShape);
    await controller.setPlacedStickers(_stickers);
    setState(() {
      _editingId = built.id;
      _isDirty = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.studioSavedToast)),
      );
    }
  }

  Future<void> _confirmDiscardAndClose() async {
    if (!_isDirty) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: Text(
          l10n.studioUnsavedTitle,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          l10n.studioUnsavedBody,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.studioDiscardAction),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _renameDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Design Name', style: TextStyle(color: Colors.white)),
        content: TextField(
          key: const Key('studio_name_field'),
          controller: _nameCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'My Soroban',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {});
              Navigator.of(ctx).pop();
            },
            child: const Text('OK', style: TextStyle(color: _accent)),
          ),
        ],
      ),
    );
  }

  void _moveLayer(int index, int delta) {
    final nextIdx = index + delta;
    if (nextIdx < 0 || nextIdx >= _stickers.length) return;
    _recordHistory();
    setState(() {
      final copy = List<PlacedSticker>.from(_stickers);
      final moved = copy.removeAt(index);
      copy.insert(nextIdx, moved);
      _stickers = copy;
    });
  }

  void _deleteSelected() {
    final sel = _selectedSticker;
    if (sel == null) return;
    _recordHistory();
    setState(() {
      _stickers = _stickers.where((s) => s.instanceId != sel.instanceId).toList();
      _selectedInstanceId =
          _stickers.isNotEmpty ? _stickers.last.instanceId : null;
    });
  }

  void _duplicateSelected() {
    final sel = _selectedSticker;
    if (sel == null) return;
    _recordHistory();
    final id = 'ps_${DateTime.now().microsecondsSinceEpoch}';
    final dup = PlacedSticker(
      instanceId: id,
      stickerId: sel.stickerId,
      x: (sel.x + 0.08).clamp(0.12, 0.88),
      y: (sel.y + 0.06).clamp(0.12, 0.88),
      scale: sel.scale,
      rotation: sel.rotation,
      opacity: sel.opacity,
      visible: true,
    );
    setState(() {
      _stickers = [..._stickers, dup];
      _selectedInstanceId = id;
    });
  }

  List<(String, String)> _slotDefs(AppLocalizations l10n) => [
        ('heavenOn', l10n.studioHeavenActive),
        ('heavenOff', l10n.studioHeavenInactive),
        ('earthOn', l10n.studioEarthActive),
        ('earthOff', l10n.studioEarthInactive),
        ('touch', l10n.studioTouchHighlight),
        ('backingTop', l10n.studioBackingTop),
        ('backingBottom', l10n.studioBackingBottom),
        ('frameOuter', l10n.studioFrameOuter),
        ('frameInner', l10n.studioFrameInner),
        ('beam', l10n.studioBeam),
        ('unitDot', l10n.studioBeamDot),
        ('rods', l10n.studioRods),
        ('numberText', l10n.studioNumberText),
        ('zeroDigit', l10n.studioZeroDigit),
        ('placeLabel', l10n.studioPlaceLabel),
        ('unitLabel', l10n.studioUnitLabel),
        ('boardSurface', l10n.studioBoardSurface),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preview = _buildPreviewTheme();
    final size = MediaQuery.sizeOf(context);
    final isLandscape = size.width >= 600 || size.width > size.height;

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmDiscardAndClose();
        }
      },
      child: Theme(
        data: ThemeData.dark(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: _bg,
          colorScheme: const ColorScheme.dark(
            primary: _accent,
            surface: _panel,
          ),
        ),
        child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Column(
            children: [
              // Pro Dark Top Action Bar with Orientation Toggle
              _buildTopBar(l10n, isLandscape: isLandscape),
              // Main Adaptive Workspace (Portrait & Landscape)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (isLandscape) {
                      final layersW =
                          (constraints.maxWidth * 0.16).clamp(92.0, 154.0);
                      final inspectorW =
                          (constraints.maxWidth * 0.27).clamp(154.0, 256.0);
                      return Row(
                        children: [
                          SizedBox(
                            width: layersW,
                            child: _buildLayersPanel(l10n, vertical: true),
                          ),
                          Expanded(child: _buildCanvasStage(preview, l10n)),
                          SizedBox(
                            width: inspectorW,
                            child: _buildInspectorPanel(l10n),
                          ),
                          _buildToolRail(l10n, vertical: true),
                        ],
                      );
                    }
                    final canvasH =
                        (constraints.maxHeight * 0.34).clamp(124.0, 210.0);
                    return Column(
                      children: [
                        _buildCanvasStage(preview, l10n, height: canvasH),
                        _buildLayersPanel(l10n, vertical: false),
                        Expanded(child: _buildInspectorPanel(l10n)),
                        _buildToolRail(l10n, vertical: false),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildTopBar(AppLocalizations l10n, {required bool isLandscape}) {
    final isLocked = _forcedLandscape != null;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('studio_close'),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            visualDensity: VisualDensity.compact,
            onPressed: _confirmDiscardAndClose,
            icon: const Icon(LucideIcons.x, color: Colors.white70, size: 19),
          ),
          IconButton(
            key: const Key('studio_undo'),
            tooltip: l10n.studioUndo,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            visualDensity: VisualDensity.compact,
            onPressed: _undoStack.isEmpty ? null : _undo,
            icon: Icon(
              LucideIcons.undo2,
              size: 17,
              color: _undoStack.isEmpty ? Colors.white24 : Colors.white,
            ),
          ),
          IconButton(
            key: const Key('studio_redo'),
            tooltip: l10n.studioRedo,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            visualDensity: VisualDensity.compact,
            onPressed: _redoStack.isEmpty ? null : _redo,
            icon: Icon(
              LucideIcons.redo2,
              size: 17,
              color: _redoStack.isEmpty ? Colors.white24 : Colors.white,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _renameDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _nameCtrl.text.trim().isEmpty
                            ? 'My Soroban'
                            : _nameCtrl.text.trim(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(LucideIcons.pencil, size: 11, color: Colors.white54),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Container(
            decoration: BoxDecoration(
              color: isLocked ? _accent.withValues(alpha: 0.16) : _surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isLocked ? _accent.withValues(alpha: 0.7) : _border,
              ),
            ),
            child: IconButton(
              key: const Key('studio_orientation_toggle'),
              tooltip: l10n.studioToggleOrientation,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              visualDensity: VisualDensity.compact,
              onPressed: () => _toggleOrientation(isLandscape),
              icon: Icon(
                isLandscape ? LucideIcons.smartphone : LucideIcons.rotateCw,
                size: 16,
                color: isLocked ? _accent : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 5),
          FilledButton.icon(
            key: const Key('studio_fullscreen_save'),
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: const Color(0xFF06201D),
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _saveDesign,
            icon: const Icon(LucideIcons.check, size: 15),
            label: Text(
              l10n.apply,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLayersPanel(AppLocalizations l10n, {required bool vertical}) {
    final addBtn = InkWell(
      key: const Key('studio_add_sticker_button'),
      borderRadius: BorderRadius.circular(8),
      onTap: () => _openStickerPicker(replaceSelected: false),
      child: Container(
        height: vertical ? 32 : 42,
        width: vertical ? double.infinity : 42,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _accent.withValues(alpha: 0.7)),
        ),
        child: const Icon(LucideIcons.plus, color: _accent, size: 18),
      ),
    );

    if (!vertical) {
      return Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: const BoxDecoration(
          color: _panel,
          border: Border(
            top: BorderSide(color: _border),
            bottom: BorderSide(color: _border),
          ),
        ),
        child: Row(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.layers, size: 14, color: _accent),
                Text(
                  l10n.studioLayers,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            addBtn,
            const SizedBox(width: 8),
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _stickers.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, idx) {
                  if (idx == _stickers.length) {
                    return Container(
                      width: 60,
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _border),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.layoutGrid,
                        size: 16,
                        color: Colors.white54,
                      ),
                    );
                  }
                  final item = _stickers[idx];
                  final st = findStickerById(item.stickerId);
                  final isSel = item.instanceId == _selectedInstanceId;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedInstanceId = item.instanceId;
                      _activeTool = _StudioTool.transform;
                    }),
                    child: Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSel ? _accent : _border,
                          width: isSel ? 1.8 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            key: Key('layer_eye_${item.instanceId}'),
                            onTap: () => _updateSelected(
                              item.copyWith(visible: !item.visible),
                              record: true,
                            ),
                            child: Icon(
                              item.visible ? LucideIcons.eye : LucideIcons.eyeOff,
                              size: 13,
                              color: item.visible ? _accent : Colors.white30,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Opacity(
                              opacity: item.visible ? 1.0 : 0.3,
                              child: st != null
                                  ? StickerPicture(sticker: st)
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(right: BorderSide(color: _border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.layers, size: 15, color: _accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.studioLayers,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          addBtn,
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                for (var i = _stickers.length - 1; i >= 0; i--)
                  _buildVerticalLayerTile(i, _stickers[i]),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _border),
                  ),
                  child: const Row(
                    children: [
                      Icon(LucideIcons.layoutGrid, size: 15, color: Colors.white60),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Abacus Board',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalLayerTile(int index, PlacedSticker item) {
    final st = findStickerById(item.stickerId);
    final isSel = item.instanceId == _selectedInstanceId;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedInstanceId = item.instanceId;
        _activeTool = _StudioTool.transform;
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: isSel ? _accent.withValues(alpha: 0.14) : _surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSel ? _accent : _border,
            width: isSel ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            GestureDetector(
              key: Key('layer_eye_${item.instanceId}'),
              onTap: () => _updateSelected(
                item.copyWith(visible: !item.visible),
                record: true,
              ),
              child: Icon(
                item.visible ? LucideIcons.eye : LucideIcons.eyeOff,
                size: 14,
                color: item.visible ? _accent : Colors.white30,
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 28,
              height: 28,
              child: Opacity(
                opacity: item.visible ? 1.0 : 0.3,
                child: st != null ? StickerPicture(sticker: st) : null,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => _moveLayer(index, 1),
                    child: const Icon(LucideIcons.chevronUp, size: 12, color: Colors.white54),
                  ),
                  InkWell(
                    onTap: () => _moveLayer(index, -1),
                    child: const Icon(LucideIcons.chevronDown, size: 12, color: Colors.white54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCanvasStage(
    SorobanThemeData preview,
    AppLocalizations l10n, {
    double? height,
  }) {
    final shapeLabel = localizedBeadShapeName(l10n, _beadShape);
    return Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 0.95,
          colors: [Color(0xFF1A1F29), Color(0xFF0E1116)],
        ),
      ),
      child: CustomPaint(
        painter: const _StudioDotGridPainter(),
        child: LayoutBuilder(
          builder: (context, stageConstraints) {
            final showChip = stageConstraints.maxHeight >= 150;
            return Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: AspectRatio(
                        aspectRatio: 16 / 6.8,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final canvasW = constraints.maxWidth;
                            final canvasH = constraints.maxHeight;
                            // Exact frame padding used by SorobanWidget when compact: true.
                            const framePad = 5.0;
                            final innerW = (canvasW - framePad * 2).clamp(60.0, 1400.0);
                            final innerH = (canvasH - framePad * 2).clamp(40.0, 420.0);
                            final baseSize = (innerH * 0.36).clamp(20.0, 92.0);
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                // Stickers render live INSIDE SorobanBackdrop strictly
                                // BEHIND the rods, reckoning beam, unit dots, and beads!
                                SorobanWidget(
                                  board: _unifiedBoard,
                                  theme: preview,
                                  beadShape: _beadShape,
                                  compact: true,
                                  showPlaceValues: false,
                                  showRodDigits: false,
                                  interactive: false,
                                  maxHeight: canvasH < 96.0 ? 96.0 : canvasH,
                                  placedStickersOverride: _stickers,
                                ),
                                // Transparent drag/select hit layer aligned 1:1 with the
                                // inner Soroban playfield — NO StickerPicture drawn on top!
                                Positioned.fill(
                                  child: Padding(
                                    padding: const EdgeInsets.all(framePad),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        for (final item in _stickers)
                                          if (item.visible)
                                            if (findStickerById(item.stickerId) != null)
                                              Positioned(
                                                left: (item.x * innerW) -
                                                    (baseSize * item.scale) / 2,
                                                top: (item.y * innerH) -
                                                    (baseSize * item.scale) / 2,
                                                width: baseSize * item.scale,
                                                height: baseSize * item.scale,
                                                child: GestureDetector(
                                                  key: Key('canvas_sticker_${item.instanceId}'),
                                                  behavior: HitTestBehavior.translucent,
                                                  onTap: () => setState(() {
                                                    _selectedInstanceId = item.instanceId;
                                                    _activeTool = _StudioTool.transform;
                                                  }),
                                                  onPanStart: (_) {
                                                    _recordHistory();
                                                    setState(() {
                                                      _selectedInstanceId = item.instanceId;
                                                      _activeTool = _StudioTool.transform;
                                                    });
                                                  },
                                                  onPanUpdate: (d) {
                                                    final nx = ((item.x * innerW +
                                                                d.delta.dx) /
                                                            innerW)
                                                        .clamp(0.06, 0.94);
                                                    final ny = ((item.y * innerH +
                                                                d.delta.dy) /
                                                            innerH)
                                                        .clamp(0.08, 0.92);
                                                    _updateSelected(
                                                      item.copyWith(x: nx, y: ny),
                                                    );
                                                  },
                                                  child: DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(10),
                                                      border: item.instanceId ==
                                                              _selectedInstanceId
                                                          ? Border.all(
                                                              color: _accent
                                                                  .withValues(alpha: 0.85),
                                                              width: 1.6,
                                                            )
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                if (showChip)
                  PositionedDirectional(
                    top: 8,
                    end: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: _panel.withValues(alpha: 0.86),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _border),
                      ),
                      child: Text(
                        '${_stickers.length} ${l10n.studioLayers} • $shapeLabel',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildToolRail(AppLocalizations l10n, {required bool vertical}) {
    final tools = [
      (_StudioTool.color, LucideIcons.palette, l10n.studioColorWheel.split(' ').first, 'studio_tool_color'),
      (_StudioTool.beads, LucideIcons.circleDot, 'Beads', 'studio_tool_beads'),
      (_StudioTool.stickers, LucideIcons.sparkles, l10n.sectionStickers.split(' ').first, 'studio_tool_stickers'),
      (_StudioTool.transform, LucideIcons.move, l10n.studioTransform, 'studio_tool_transform'),
    ];

    final children = tools.map((t) {
      final (tool, icon, label, keyStr) = t;
      final isSel = _activeTool == tool;
      return InkWell(
        key: Key(keyStr),
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          if (tool == _StudioTool.stickers) {
            _openStickerPicker(replaceSelected: false);
          } else {
            setState(() => _activeTool = tool);
          }
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: vertical ? 4 : 4,
            vertical: vertical ? 8 : 6,
          ),
          decoration: BoxDecoration(
            color: isSel ? _accent.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isSel ? Border.all(color: _accent.withValues(alpha: 0.6)) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: isSel ? _accent : Colors.white70),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: isSel ? _accent : Colors.white60,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
    }).toList();

    return Container(
      width: vertical ? 72 : double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _panel,
        border: vertical
            ? const Border(left: BorderSide(color: _border))
            : const Border(top: BorderSide(color: _border)),
      ),
      child: vertical
          ? SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  for (final w in children)
                    Padding(padding: const EdgeInsets.only(bottom: 6), child: w),
                ],
              ),
            )
          : Row(
              children: [
                for (final w in children) Expanded(child: w),
              ],
            ),
    );
  }

  Widget _buildInspectorPanel(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(
          top: BorderSide(color: _border),
          left: BorderSide(color: _border),
        ),
      ),
      child: switch (_activeTool) {
        _StudioTool.color => _buildColorInspector(l10n),
        _StudioTool.beads => _buildBeadsInspector(l10n),
        _StudioTool.transform => _buildTransformInspector(l10n),
        _StudioTool.stickers => _buildColorInspector(l10n),
      },
    );
  }

  Widget _buildColorInspector(AppLocalizations l10n) {
    final controller = AppScope.of(context);
    final palette = normalizeProPalette20(controller.settings.customStudioPalette);
    final slots = _slotDefs(l10n);
    final curSlotLabel = slots
        .firstWhere((e) => e.$1 == _selectedSlot, orElse: () => slots.first)
        .$2;
    final curColor = _colorForSlot(_selectedSlot);
    final hexLabel =
        '#${(curColor.toARGB32() & 0x00FFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

    return ListView(
      children: [
        // Hero CTA: Open Pro HSV Hue Ring + Diamond + RGB/HEX Picker with live HEX pill
        LayoutBuilder(
          builder: (context, btnConstraints) {
            final showFullPrefix = btnConstraints.maxWidth >= 260;
            final showHex = btnConstraints.maxWidth >= 185;
            return FilledButton.icon(
              key: const Key('studio_open_color_wheel'),
              style: FilledButton.styleFrom(
                backgroundColor: _surface,
                foregroundColor: Colors.white,
                side: const BorderSide(color: _accent, width: 1.3),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _openProWheel(curSlotLabel),
              icon: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: curColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
              ),
              label: Row(
                children: [
                  Expanded(
                    child: Text(
                      showFullPrefix
                          ? '${l10n.studioColorWheel} • $curSlotLabel'
                          : curSlotLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (showHex) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _border),
                      ),
                      child: Text(
                        hexLabel,
                        style: const TextStyle(
                          color: _accent,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: slots.map((entry) {
            final (key, label) = entry;
            final c = _colorForSlot(key);
            final isSel = _selectedSlot == key;
            return ChoiceChip(
              key: Key('color_slot_$key'),
              visualDensity: VisualDensity.compact,
              selectedColor: _accent.withValues(alpha: 0.22),
              backgroundColor: _surface,
              side: BorderSide(
                color: isSel ? _accent : _border,
                width: isSel ? 1.6 : 1.0,
              ),
              avatar: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white60, width: 0.8),
                ),
              ),
              label: Text(
                label,
                style: TextStyle(
                  color: isSel ? _accent : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              selected: isSel,
              onSelected: (_) => setState(() => _selectedSlot = key),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.studioPalette,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (var i = 0; i < palette.length; i++)
              if (palette[i] != 0)
                GestureDetector(
                  key: Key('quick_palette_$i'),
                  onTap: () => _setSlotColor(_selectedSlot, Color(palette[i])),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Color(palette[i]),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: curColor.toARGB32() == palette[i]
                            ? _accent
                            : Colors.white24,
                        width: curColor.toARGB32() == palette[i] ? 2.2 : 1.0,
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ],
    );
  }

  Widget _buildBeadsInspector(AppLocalizations l10n) {
    return ListView(
      children: [
        DropdownButtonFormField<MaterialCategory>(
          initialValue: _material,
          dropdownColor: _surface,
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            labelText: l10n.studioMaterialBase,
            labelStyle: const TextStyle(color: Colors.white60),
            filled: true,
            fillColor: _surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _border),
            ),
          ),
          items: const [
            DropdownMenuItem(value: MaterialCategory.wood, child: Text('Wood')),
            DropdownMenuItem(value: MaterialCategory.glass, child: Text('Glass')),
            DropdownMenuItem(
              value: MaterialCategory.ceramic,
              child: Text('Ceramic'),
            ),
          ],
          onChanged: (v) {
            if (v == null) return;
            _recordHistory();
            setState(() => _material = v);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<BeadShape>(
          initialValue: _beadShape,
          dropdownColor: _surface,
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            labelText: l10n.beadShape,
            labelStyle: const TextStyle(color: Colors.white60),
            filled: true,
            fillColor: _surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _border),
            ),
          ),
          items: BeadShape.values
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(localizedBeadShapeName(l10n, s)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v == null) return;
            _recordHistory();
            setState(() => _beadShape = v);
          },
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: const Icon(LucideIcons.palette, color: _accent, size: 18),
          title: Text(
            l10n.studioBoardSurface,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          subtitle: Text(
            l10n.studioBoardSurfaceNote,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          trailing: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: _boardSurfaceColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white54, width: 1.2),
            ),
          ),
          onTap: () {
            setState(() {
              _selectedSlot = 'boardSurface';
              _activeTool = _StudioTool.color;
            });
          },
        ),
      ],
    );
  }

  Widget _buildTransformInspector(AppLocalizations l10n) {
    final sel = _selectedSticker;
    if (sel == null) {
      return Center(
        child: FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            backgroundColor: _surface,
            foregroundColor: _accent,
          ),
          onPressed: () => _openStickerPicker(replaceSelected: false),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: Text(l10n.sectionStickers),
        ),
      );
    }

    return ListView(
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: Colors.white,
                side: const BorderSide(color: _border),
              ),
              onPressed: () => _openStickerPicker(replaceSelected: true),
              icon: const Icon(LucideIcons.refreshCw, size: 14),
              label: const Text('Swap', style: TextStyle(fontSize: 11.5)),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: _accent,
                side: const BorderSide(color: _border),
              ),
              onPressed: _duplicateSelected,
              icon: const Icon(LucideIcons.copy, size: 14),
              label: const Text('Copy', style: TextStyle(fontSize: 11.5)),
            ),
            IconButton.outlined(
              key: const Key('studio_delete_sticker'),
              visualDensity: VisualDensity.compact,
              color: const Color(0xFFEF4444),
              onPressed: _deleteSelected,
              icon: const Icon(LucideIcons.trash2, size: 16),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _DarkSliderRow(
          label: 'Size',
          valueLabel: '${sel.scale.toStringAsFixed(1)}×',
          value: sel.scale,
          min: 0.4,
          max: 2.2,
          onChanged: (v) => _updateSelected(sel.copyWith(scale: v)),
        ),
        _DarkSliderRow(
          label: 'Rotate',
          valueLabel: '${(sel.rotation * 57.2958).round()}°',
          value: sel.rotation,
          min: -3.14,
          max: 3.14,
          onChanged: (v) => _updateSelected(sel.copyWith(rotation: v)),
        ),
        _DarkSliderRow(
          label: 'Opacity',
          valueLabel: '${(sel.opacity * 100).round()}%',
          value: sel.opacity,
          min: 0.2,
          max: 1.0,
          onChanged: (v) => _updateSelected(sel.copyWith(opacity: v)),
        ),
      ],
    );
  }
}

class _DarkSliderRow extends StatelessWidget {
  const _DarkSliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: const Color(0xFF2DD4BF),
            inactiveColor: Colors.white12,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            valueLabel,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _StudioDotGridPainter extends CustomPainter {
  const _StudioDotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2E3645).withValues(alpha: 0.45);
    const step = 18.0;
    for (var y = step * 0.5; y < size.height; y += step) {
      for (var x = step * 0.5; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StudioDotGridPainter oldDelegate) => false;
}
