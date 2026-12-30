import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/brand_palette.dart';

/// Default 15 vibrant starter colors for the 4×5 (20-slot) Pro Palette Grid.
/// Slots 15..19 start empty (`0x00000000`) so users can save their own colors.
const List<int> kDefaultProPalette20 = [
  0xFF000000, // Black
  0xFFFFFFFF, // White
  0xFF7C4DFF, // Violet
  0xFF536DFE, // Indigo
  0xFF29B6F6, // Sky
  0xFF26E0DF, // Teal / Cyan
  0xFF22C55E, // Emerald
  0xFFADDE52, // Lime
  0xFFFFCA28, // Amber Gold
  0xFFFF9100, // Orange
  0xFFFF6E40, // Coral
  0xFFFF4081, // Hot Pink
  0xFFEF4444, // Crimson
  0xFFB91C1C, // Ruby
  0xFF8D5524, // Wood Brown
  0, // User slot 16
  0, // User slot 17
  0, // User slot 18
  0, // User slot 19
  0, // User slot 20
];

/// Normalizes a persisted custom palette to exactly 20 slots.
List<int> normalizeProPalette20(List<int> saved) {
  final out = List<int>.from(kDefaultProPalette20);
  for (var i = 0; i < saved.length && i < 20; i++) {
    out[i] = saved[i];
  }
  return out;
}

/// Pro Dark Studio **HSV Hue Ring + Rotated Saturation–Value Diamond** color
/// picker dialog inspired by pro art/layer editors (ibisPaint / Procreate).
///
/// Features:
/// - 360° circular **Hue Ring** with crisp indicator knob
/// - Inner **45°-rotated Saturation–Value Diamond** with smooth bilinear HSV fill
/// - Toggleable **RGB sliders (0–255)** + **#RRGGBB Hex** input field
/// - **4×5 (20-slot) Custom Palette**: tap filled slot to pick, tap empty slot
///   (or long-press any slot) to save current color & persist across restarts.
class ProHsvColorWheelDialog extends StatefulWidget {
  const ProHsvColorWheelDialog({
    super.key,
    required this.initialColor,
    required this.initialPalette,
    required this.title,
    this.onPaletteChanged,
  });

  final Color initialColor;
  final List<int> initialPalette;
  final String title;
  final ValueChanged<List<int>>? onPaletteChanged;

  static Future<Color?> show(
    BuildContext context, {
    required Color initialColor,
    required List<int> initialPalette,
    required String title,
    ValueChanged<List<int>>? onPaletteChanged,
  }) {
    return showDialog<Color>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => ProHsvColorWheelDialog(
        initialColor: initialColor,
        initialPalette: initialPalette,
        title: title,
        onPaletteChanged: onPaletteChanged,
      ),
    );
  }

  @override
  State<ProHsvColorWheelDialog> createState() => _ProHsvColorWheelDialogState();
}

class _ProHsvColorWheelDialogState extends State<ProHsvColorWheelDialog> {
  static const _bg = kBrandNavySurface;
  static const _panel = kBrandNavyElevated;
  static const _border = kBrandNavyOutline;
  static const _accent = kBrandTeal;

  late HSVColor _hsv;
  late List<int> _palette;
  late TextEditingController _hexCtrl;
  bool _showSliders = false;
  String? _statusHint;

  Color get _currentColor => _hsv.toColor();

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
    _palette = normalizeProPalette20(widget.initialPalette);
    _hexCtrl = TextEditingController(text: _formatHex(_currentColor));
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  String _formatHex(Color c) =>
      '#${(c.toARGB32() & 0x00FFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';

  void _setHsv(HSVColor next, {bool updateHex = true}) {
    setState(() {
      _hsv = next;
      _statusHint = null;
      if (updateHex) {
        final h = _formatHex(_currentColor);
        if (_hexCtrl.text != h) {
          _hexCtrl.value = TextEditingValue(
            text: h,
            selection: TextSelection.collapsed(offset: h.length),
          );
        }
      }
    });
  }

  void _onHexSubmitted(String raw) {
    final cleaned = raw.trim().replaceAll('#', '');
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) {
        _setHsv(HSVColor.fromColor(Color(parsed)), updateHex: false);
      }
    }
  }

  void _saveColorToSlot(int idx) {
    final argb = _currentColor.toARGB32();
    setState(() {
      _palette[idx] = argb;
      _statusHint = 'Saved ${_formatHex(_currentColor)}';
    });
    widget.onPaletteChanged?.call(List<int>.from(_palette));
    HapticFeedback.selectionClick();
  }

  void _onSlotTap(int idx) {
    final val = _palette[idx];
    if (val == 0) {
      _saveColorToSlot(idx);
    } else {
      _setHsv(HSVColor.fromColor(Color(val)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final isWide = screen.width >= 540;
    final maxW = isWide ? 600.0 : (screen.width - 24).clamp(290.0, 420.0);

    return Dialog(
      backgroundColor: _bg,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: _border, width: 1.2),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxW,
          maxHeight: (screen.height - 32).clamp(320.0, 620.0),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top bar: Close (X) | Eyedropper + Swatch + Sliders Toggle | Confirm (✓)
              Row(
                children: [
                  IconButton(
                    key: const Key('pro_picker_cancel'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x, color: Colors.white70, size: 22),
                  ),
                  const SizedBox(width: 4),
                  Icon(LucideIcons.pipette, color: _accent.withValues(alpha: 0.9), size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: _currentColor,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _formatHex(_currentColor),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    key: const Key('pro_picker_toggle_sliders'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _showSliders = !_showSliders),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _showSliders ? _accent.withValues(alpha: 0.22) : _panel,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _showSliders ? _accent : _border,
                        ),
                      ),
                      child: Icon(
                        LucideIcons.slidersHorizontal,
                        color: _showSliders ? _accent : Colors.white70,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key('pro_picker_confirm'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(_currentColor),
                    icon: const Icon(LucideIcons.check, color: _accent, size: 24),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_statusHint != null)
                    Text(
                      _statusHint!,
                      style: const TextStyle(
                        color: _accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              // Main Area: Wheel+Diamond (Left) + 4x5 Custom Palette (Right)
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildWheelOrSliders(220),
                    const SizedBox(width: 18),
                    Expanded(child: _buildPaletteGrid()),
                  ],
                )
              else
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildWheelOrSliders(210),
                    const SizedBox(height: 14),
                    _buildPaletteGrid(),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWheelOrSliders(double wheelSize) {
    if (_showSliders) {
      final r = (_currentColor.r * 255).round();
      final g = (_currentColor.g * 255).round();
      final b = (_currentColor.b * 255).round();
      return SizedBox(
        width: wheelSize + 24,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _RgbSliderRow(
                label: 'R',
                value: r,
                activeColor: const Color(0xFFEF4444),
                onChanged: (nv) => _setHsv(
                  HSVColor.fromColor(Color.fromARGB(255, nv, g, b)),
                ),
              ),
              _RgbSliderRow(
                label: 'G',
                value: g,
                activeColor: const Color(0xFF22C55E),
                onChanged: (nv) => _setHsv(
                  HSVColor.fromColor(Color.fromARGB(255, r, nv, b)),
                ),
              ),
              _RgbSliderRow(
                label: 'B',
                value: b,
                activeColor: const Color(0xFF3B82F6),
                onChanged: (nv) => _setHsv(
                  HSVColor.fromColor(Color.fromARGB(255, r, g, nv)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('pro_picker_hex_field'),
                controller: _hexCtrl,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'HEX (#RRGGBB)',
                  labelStyle: const TextStyle(color: Colors.white60, fontSize: 11),
                  filled: true,
                  fillColor: _bg,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _accent),
                  ),
                ),
                onChanged: _onHexSubmitted,
                onSubmitted: _onHexSubmitted,
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: HsvDiamondColorWheel(
        key: const Key('pro_hsv_diamond_wheel'),
        size: wheelSize,
        hsvColor: _hsv,
        onChanged: _setHsv,
      ),
    );
  }

  Widget _buildPaletteGrid() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.0,
          ),
          itemCount: 20,
          itemBuilder: (context, idx) {
            final argb = _palette[idx];
            final isEmpty = argb == 0;
            final isSelected =
                !isEmpty && argb == _currentColor.toARGB32();
            return GestureDetector(
              key: Key('pro_palette_slot_$idx'),
              onTap: () => _onSlotTap(idx),
              onLongPress: () => _saveColorToSlot(idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                decoration: BoxDecoration(
                  color: isEmpty ? Colors.transparent : Color(argb),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected
                        ? _accent
                        : (isEmpty
                            ? Colors.white.withValues(alpha: 0.42)
                            : Colors.white.withValues(alpha: 0.20)),
                    width: isSelected ? 2.4 : 1.1,
                  ),
                ),
                child: isEmpty
                    ? Icon(
                        LucideIcons.plus,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.35),
                      )
                    : null,
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          'Tap empty slot or long-press any slot to save color',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.50),
            fontSize: 10,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _RgbSliderRow extends StatelessWidget {
  const _RgbSliderRow({
    required this.label,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final int value;
  final Color activeColor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 16,
          child: Text(
            label,
            style: TextStyle(
              color: activeColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              min: 0,
              max: 255,
              value: value.toDouble(),
              activeColor: activeColor,
              inactiveColor: Colors.white12,
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Custom-painted **360° HSV Hue Ring + Inner Rotated Saturation–Value Diamond**.
class HsvDiamondColorWheel extends StatefulWidget {
  const HsvDiamondColorWheel({
    super.key,
    required this.size,
    required this.hsvColor,
    required this.onChanged,
  });

  final double size;
  final HSVColor hsvColor;
  final ValueChanged<HSVColor> onChanged;

  @override
  State<HsvDiamondColorWheel> createState() => _HsvDiamondColorWheelState();
}

enum _WheelDragTarget { none, ring, diamond }

class _HsvDiamondColorWheelState extends State<HsvDiamondColorWheel> {
  _WheelDragTarget _target = _WheelDragTarget.none;

  double get _outerR => widget.size / 2;
  double get _ringWidth => widget.size * 0.135;
  double get _innerR => _outerR - _ringWidth;
  // Half-side of the inscribed 45°-rotated square (diamond).
  double get _diamondHalf => (_innerR - 4) / math.sqrt2;

  void _handlePointer(Offset local, {bool start = false}) {
    final center = Offset(_outerR, _outerR);
    final rel = local - center;
    final dist = rel.distance;

    if (start) {
      if (dist >= _innerR - 4) {
        _target = _WheelDragTarget.ring;
      } else {
        _target = _WheelDragTarget.diamond;
      }
    }

    if (_target == _WheelDragTarget.ring) {
      var angle = math.atan2(rel.dy, rel.dx) * 180.0 / math.pi;
      if (angle < 0) angle += 360.0;
      widget.onChanged(widget.hsvColor.withHue(angle));
    } else if (_target == _WheelDragTarget.diamond) {
      // Un-rotate by +45° (inverse of canvas.rotate(-pi/4)):
      // rx = (dx - dy)/sqrt2 in [-half, +half] -> S = (rx + half) / (2*half)
      // ry = (dx + dy)/sqrt2 in [-half, +half] -> V = 1 - (ry + half) / (2*half)
      final h = _diamondHalf;
      final invSqrt2 = 1.0 / math.sqrt2;
      final rx = (rel.dx - rel.dy) * invSqrt2;
      final ry = (rel.dx + rel.dy) * invSqrt2;
      final sat = ((rx + h) / (2 * h)).clamp(0.0, 1.0);
      final val = (1.0 - (ry + h) / (2 * h)).clamp(0.0, 1.0);
      widget.onChanged(
        widget.hsvColor.withSaturation(sat).withValue(val),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (d) => _handlePointer(d.localPosition, start: true),
      onPanUpdate: (d) => _handlePointer(d.localPosition),
      onPanEnd: (_) => _target = _WheelDragTarget.none,
      onTapDown: (d) {
        _handlePointer(d.localPosition, start: true);
        _target = _WheelDragTarget.none;
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _HsvDiamondPainter(
            hsv: widget.hsvColor,
            ringWidth: _ringWidth,
            diamondHalf: _diamondHalf,
          ),
        ),
      ),
    );
  }
}

class _HsvDiamondPainter extends CustomPainter {
  _HsvDiamondPainter({
    required this.hsv,
    required this.ringWidth,
    required this.diamondHalf,
  });

  final HSVColor hsv;
  final double ringWidth;
  final double diamondHalf;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final midR = size.width / 2 - ringWidth / 2;

    // 1. 360° Hue Ring
    const hueColors = [
      Color(0xFFFF0000),
      Color(0xFFFFFF00),
      Color(0xFF00FF00),
      Color(0xFF00FFFF),
      Color(0xFF0000FF),
      Color(0xFFFF00FF),
      Color(0xFFFF0000),
    ];
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth
      ..shader = const SweepGradient(colors: hueColors).createShader(
        Rect.fromCircle(center: center, radius: midR),
      );
    canvas.drawCircle(center, midR, ringPaint);

    // 2. Inner 45°-rotated Saturation–Value Diamond
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 4);

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: diamondHalf * 2,
      height: diamondHalf * 2,
    );

    final huePure = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();

    // Base horizontal White -> Pure Hue (Saturation)
    final satPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Colors.white, huePure],
      ).createShader(rect);
    canvas.drawRect(rect, satPaint);

    // Vertical Transparent -> Black overlay (Value)
    final valPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
      ).createShader(rect);
    canvas.drawRect(rect, valPaint);

    // Hairline diamond outline
    canvas.drawRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.35),
    );

    // Diamond knob (Saturation / Value)
    final knobX = rect.left + hsv.saturation * rect.width;
    final knobY = rect.top + (1.0 - hsv.value) * rect.height;
    final svKnob = Offset(knobX, knobY);
    canvas.drawCircle(
      svKnob,
      8.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.black.withValues(alpha: 0.6),
    );
    canvas.drawCircle(
      svKnob,
      7.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = Colors.white,
    );
    canvas.drawCircle(svKnob, 5.8, Paint()..color = hsv.toColor());
    canvas.restore();

    // 3. Hue ring knob
    final rad = hsv.hue * math.pi / 180.0;
    final hueKnob = Offset(
      center.dx + midR * math.cos(rad),
      center.dy + midR * math.sin(rad),
    );
    canvas.drawCircle(
      hueKnob,
      ringWidth * 0.48,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white,
    );
    canvas.drawCircle(
      hueKnob,
      ringWidth * 0.48 + 1.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.black.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _HsvDiamondPainter old) =>
      old.hsv != hsv ||
      old.ringWidth != ringWidth ||
      old.diamondHalf != diamondHalf;
}
