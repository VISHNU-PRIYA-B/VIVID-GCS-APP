import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_theme.dart';

// ── Label chip ────────────────────────────────────────────────────────────────
class GcsChip extends StatelessWidget {
  final String label;
  final Color color;

  const GcsChip({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: AppTheme.body(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────
class GcsSectionLabel extends StatelessWidget {
  final String text;
  final Color? color;

  const GcsSectionLabel(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTheme.body(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        color: color ?? AppTheme.textMid,
        letterSpacing: 1.3,
      ),
    );
  }
}

// ── Value display (telemetry tiles, stats) ───────────────────────────────────
class GcsMonoValue extends StatelessWidget {
  final String value;
  final String unit;
  final Color? color;
  final double fontSize;

  const GcsMonoValue({
    super.key,
    required this.value,
    required this.unit,
    this.color,
    this.fontSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: value,
            style: AppTheme.mono(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color ?? AppTheme.textHi,
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: ' $unit',
            style: AppTheme.body(
              fontSize: fontSize * 0.46,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMid,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card container ────────────────────────────────────────────────────────────
class GcsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final Color? bgColor;
  final VoidCallback? onTap;
  final double radius;

  const GcsCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.bgColor,
    this.onTap,
    this.radius = AppTheme.rLg,
  });

  @override
  Widget build(BuildContext context) {
    // Small legacy radii (≤ 8) are lifted to the softer design-system radius.
    final r = radius <= 8 ? AppTheme.rLg : radius;
    final content = Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: AppTheme.card(
        radius: r,
        color: bgColor,
        borderColor: borderColor,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        borderRadius: BorderRadius.circular(r),
        child: content,
      ),
    );
  }
}

// ── Primary action button ─────────────────────────────────────────────────────
class GcsButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final bool outlined;

  const GcsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.isLoading = false,
    this.icon,
    this.width,
    this.outlined = false,
  });

  /// "REFRESH LIST" → "Refresh List" (display only; caller text unchanged).
  static String _pretty(String s) {
    if (s != s.toUpperCase() || !s.contains(RegExp(r'[A-Z]'))) return s;
    return s
        .toLowerCase()
        .split(' ')
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.cyan;
    final fgOnFill = AppTheme.on(c);
    final enabled = !isLoading && onPressed != null;
    return SizedBox(
      width: width,
      height: 52,
      child: outlined
          ? OutlinedButton(
              onPressed: isLoading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: c,
                backgroundColor: c.withOpacity(0.06),
                side: BorderSide(color: c.withOpacity(0.45), width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.rMd),
                ),
              ),
              child: _label(c),
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.rMd),
                boxShadow: enabled ? AppTheme.glow(c, strength: 0.30) : null,
              ),
              child: ElevatedButton(
                onPressed: isLoading ? null : onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: c,
                  foregroundColor: fgOnFill,
                  disabledBackgroundColor: c.withOpacity(0.3),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.rMd),
                  ),
                ),
                child: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: fgOnFill,
                        ),
                      )
                    : _label(fgOnFill),
              ),
            ),
    );
  }

  Widget _label(Color fg) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[
        Icon(icon, size: 18, color: fg),
        const SizedBox(width: 10),
      ],
      Flexible(
        child: Text(
          _pretty(label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
            color: fg,
          ),
        ),
      ),
    ],
  );
}

// ── GCS text field ────────────────────────────────────────────────────────────
class GcsTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;
  final void Function(String)? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  const GcsTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.prefixIcon,
    this.validator,
    this.textInputAction,
    this.onEditingComplete,
    this.onChanged,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    final light = AppTheme.isLightMode.value;
    final base = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.rMd),
      borderSide: BorderSide(color: AppTheme.borderDim),
    );
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onEditingComplete: onEditingComplete,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      validator: validator,
      cursorColor: AppTheme.cyan,
      style: AppTheme.body(
        color: AppTheme.textHi,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffixIcon,
        prefixIcon: prefixIcon,
        filled: true,
        fillColor: light
            ? const Color(0xFFF4F6FC)
            : AppTheme.bgRaised.withOpacity(0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: base,
        enabledBorder: base,
        focusedBorder: base.copyWith(
          borderSide: BorderSide(color: AppTheme.cyan, width: 1.6),
        ),
        errorBorder: base.copyWith(borderSide: BorderSide(color: AppTheme.red)),
        focusedErrorBorder: base.copyWith(
          borderSide: BorderSide(color: AppTheme.red, width: 1.6),
        ),
        hintStyle: AppTheme.body(color: AppTheme.textLo, fontSize: 14),
        labelStyle: AppTheme.body(
          fontSize: 13,
          color: AppTheme.textMid,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: AppTheme.body(
          fontSize: 13,
          color: AppTheme.cyan,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Pulse dot (status indicator) ─────────────────────────────────────────────
class PulseDot extends StatefulWidget {
  final Color color;
  final double size;
  final bool pulse;

  const PulseDot({
    super.key,
    required this.color,
    this.size = 8,
    this.pulse = true,
  });

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _anim = Tween(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    if (widget.pulse) _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.pulse) {
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      );
    }
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Opacity(
        opacity: _anim.value,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.4 * _anim.value),
                blurRadius: widget.size * 1.5,
                spreadRadius: widget.size * 0.3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Scanline overlay painter ──────────────────────────────────────────────────
class ScanlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x04FFFFFF)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Corner bracket decoration ─────────────────────────────────────────────────
class CornerBracket extends StatelessWidget {
  final Color?
  color; // 👉 FIXED: Made nullable to support dynamic AppTheme.cyan
  final double size;
  final double thickness;

  const CornerBracket({
    super.key,
    this.color,
    this.size = 16,
    this.thickness = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BracketPainter(color ?? AppTheme.cyan, thickness),
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  final Color color;
  final double t;

  _BracketPainter(this.color, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = t
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    final path = Path()
      ..moveTo(0, size.height * 0.5)
      ..lineTo(0, 0)
      ..lineTo(size.width * 0.5, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Background painter ────────────────────────────────────────────────────────
/// Kept under its original name so every screen picks it up unchanged.
/// Paints the active theme's canvas gradient plus its backdrop pattern
/// (grid, waves, dot-matrix, carbon hatch, scan-lines or plain).
class GridPainter extends CustomPainter {
  final Color color;
  final double spacing;

  const GridPainter({this.color = const Color(0xFF111820), this.spacing = 28});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final spec = AppTheme.spec;
    final light = spec.isLight;
    final w = size.width, h = size.height;

    // 1. Canvas gradient
    canvas.drawRect(
      rect,
      Paint()..shader = AppTheme.canvasGradient.createShader(rect),
    );

    // 2. Soft accent glow (skipped for the flat tactical HUD)
    if (spec.cardStyle != GcsCardStyle.flat) {
      final c = Offset(w * 0.85, h * 0.08);
      final r = size.shortestSide * 0.9;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppTheme.cyan.withOpacity(light ? 0.06 : 0.08),
              AppTheme.cyan.withOpacity(0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // 3. Pattern
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    switch (spec.backdrop) {
      case GcsBackdrop.grid:
        final step = spacing <= 0 ? 28.0 : spacing;
        line.color = AppTheme.borderDim.withOpacity(light ? 0.6 : 0.45);
        for (double x = 0; x < w; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), line);
        }
        for (double y = 0; y < h; y += step) {
          canvas.drawLine(Offset(0, y), Offset(w, y), line);
        }
        break;
      case GcsBackdrop.waves:
        final base = AppTheme.cyan;
        for (int i = 0; i < 7; i++) {
          final t = i / 6.0;
          final y0 = h * (0.10 + 0.05 * t);
          final path = Path()
            ..moveTo(-w * 0.05, y0 + h * 0.10)
            ..cubicTo(
              w * 0.20,
              y0 - h * (0.12 + 0.04 * t),
              w * 0.45,
              y0 + h * (0.22 - 0.03 * t),
              w * 1.05,
              y0 - h * (0.02 + 0.06 * t),
            );
          line
            ..strokeWidth = i == 3 ? 1.6 : 1.0
            ..color = (light ? base : Color.lerp(base, Colors.white, 0.4)!)
                .withOpacity((light ? 0.13 : 0.09) * (1 - (t - 0.5).abs()));
          canvas.drawPath(path, line);
        }
        break;
      case GcsBackdrop.dots:
        // Dot-matrix field that fades out towards the bottom.
        const step = 18.0;
        final dot = Paint();
        for (double y = step / 2; y < h; y += step) {
          final fade = (1 - y / h).clamp(0.0, 1.0);
          dot.color = (light ? Colors.black : Colors.white).withOpacity(
            light ? 0.03 + 0.09 * fade : 0.02 + 0.07 * fade,
          );
          for (double x = step / 2; x < w; x += step) {
            canvas.drawCircle(Offset(x, y), 1.1, dot);
          }
        }
        break;
      case GcsBackdrop.hatch:
        // Carbon-fibre style diagonal hatch.
        line.color = AppTheme.borderDim.withOpacity(0.35);
        for (double d = -h; d < w; d += 14) {
          canvas.drawLine(Offset(d, h), Offset(d + h, 0), line);
        }
        break;
      case GcsBackdrop.scan:
        // Fine horizontal scan-lines with a brighter band near the top.
        for (double y = 0; y < h; y += 4) {
          final band = (1 - ((y - h * 0.18).abs() / (h * 0.5))).clamp(0.0, 1.0);
          line.color = AppTheme.cyan.withOpacity(0.012 + 0.03 * band);
          canvas.drawLine(Offset(0, y), Offset(w, y), line);
        }
        break;
      case GcsBackdrop.plain:
        break;
    }

    // 4. Bottom vignette for depth (dark themes)
    if (!light) {
      final v = Rect.fromLTWH(0, h * 0.6, w, h * 0.4);
      canvas.drawRect(
        v,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black.withOpacity(0.35)],
          ).createShader(v),
      );
    }
  }

  @override
  // Callers pass a theme-derived colour, so a theme switch repaints.
  bool shouldRepaint(GridPainter old) =>
      old.color != color || old.spacing != spacing;
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const StatusBadge({super.key, required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseDot(color: color, size: 6),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.body(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded tinted icon badge used inside tiles (like the reference app's
/// money-bag / bolt / leaf icons).
class _TileIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _TileIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 14, color: color),
    );
  }
}

class StatusTile extends StatelessWidget {
  final String label, status;
  final IconData icon;
  final Color color;
  const StatusTile({
    super.key,
    required this.label,
    required this.status,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: AppTheme.card(radius: AppTheme.rMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              _TileIcon(icon: icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMid,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                status,
                style: AppTheme.display(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TeleTile extends StatelessWidget {
  final String label, value, unit;
  final IconData icon;
  final Color color;
  const TeleTile({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: AppTheme.card(radius: AppTheme.rMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              _TileIcon(icon: icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMid,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: GcsMonoValue(
                value: value,
                unit: unit,
                color: color,
                fontSize: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Theme button (opens the theme picker) ───────────────────────────────────
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeId,
      builder: (context, _, __) {
        return IconButton(
          icon: Icon(Icons.palette_outlined, color: AppTheme.textHi),
          onPressed: () => showGcsThemePicker(context),
          tooltip: 'UI Theme',
          splashRadius: 24,
        );
      },
    );
  }
}

/// Opens the theme picker as a bottom sheet.
Future<void> showGcsThemePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeId,
      builder: (ctx, _, __) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: AppTheme.bgPanel,
          borderRadius: BorderRadius.circular(AppTheme.rXl),
          border: Border.all(color: AppTheme.borderDim),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderMid,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'UI Theme',
                  style: AppTheme.display(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textHi,
                  ),
                ),
                const SizedBox(height: 14),
                const GcsThemeSelector(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Theme selector: style filter + swatch row + live preview.
/// Used in Settings and in the theme picker sheet.
class GcsThemeSelector extends StatefulWidget {
  const GcsThemeSelector({super.key});

  @override
  State<GcsThemeSelector> createState() => _GcsThemeSelectorState();
}

class _GcsThemeSelectorState extends State<GcsThemeSelector> {
  static const _filters = ['All', 'Bright', 'Dark', 'Glass'];
  int _filter = 0;

  bool _matches(GcsThemeSpec t) {
    switch (_filter) {
      case 1: // Bright / light canvases
        return t.isLight;
      case 2: // Dark canvases
        return !t.isLight;
      case 3: // Frosted-glass card style (light or dark)
        return t.cardStyle == GcsCardStyle.glass;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeId,
      builder: (context, currentId, _) {
        final current = AppTheme.spec;
        final list = GcsThemes.all.where(_matches).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Segmented filter (Translucent / Classic / Dynamic style)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.bgRaised.withOpacity(0.6),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                children: List.generate(_filters.length, (i) {
                  final on = i == _filter;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _filter = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: on ? AppTheme.bgCardHover : Colors.transparent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _filters[i],
                          style: AppTheme.body(
                            fontSize: 13,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                            color: on ? AppTheme.textHi : AppTheme.textLo,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            // Swatches
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final t = list[i];
                  final selected = t.id == currentId;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      AppTheme.setTheme(t.id);
                    },
                    child: SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          _ThemeSwatch(spec: t, selected: selected),
                          const SizedBox(height: 6),
                          Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              fontSize: 10,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? AppTheme.textHi
                                  : AppTheme.textMid,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            _ThemePreview(spec: current),
          ],
        );
      },
    );
  }
}

/// Quartered circle swatch: canvas · card · primary · telemetry.
class _ThemeSwatch extends StatelessWidget {
  final GcsThemeSpec spec;
  final bool selected;
  const _ThemeSwatch({required this.spec, required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppTheme.textHi : AppTheme.borderDim,
          width: selected ? 2.4 : 1,
        ),
      ),
      child: ClipOval(
        child: CustomPaint(painter: _SwatchPainter(spec)),
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  final GcsThemeSpec s;
  _SwatchPainter(this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint();
    // top half = canvas, bottom-left = card, bottom-right = primary,
    // centre dot = telemetry colour.
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 2), p..color = s.bgRaised);
    canvas.drawRect(Rect.fromLTWH(0, h / 2, w / 2, h / 2), p..color = s.bg);
    canvas.drawRect(
      Rect.fromLTWH(w / 2, h / 2, w / 2, h / 2),
      p..color = s.primary,
    );
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.14, p..color = s.tele);
    canvas.drawCircle(
      Offset(w / 2, h / 2),
      w * 0.14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = s.bg,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.s.id != s.id;
}

/// Small live preview of the active theme (card style, fonts, colours).
class _ThemePreview extends StatelessWidget {
  final GcsThemeSpec spec;
  const _ThemePreview({required this.spec});

  String get _styleLabel {
    switch (spec.cardStyle) {
      case GcsCardStyle.flat:
        return 'Flat panels';
      case GcsCardStyle.soft:
        return 'Soft cards';
      case GcsCardStyle.glass:
        return 'Frosted glass';
      case GcsCardStyle.outline:
        return 'Outlined instruments';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.rLg),
      child: CustomPaint(
        painter: GridPainter(spacing: 22, color: AppTheme.borderDim),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spec.name,
                      style: AppTheme.display(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textHi,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      spec.tagline,
                      style: AppTheme.body(fontSize: 11, color: AppTheme.textMid),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        GcsChip(label: _styleLabel, color: AppTheme.cyan),
                        GcsChip(
                          label: spec.isLight ? 'Light' : 'Dark',
                          color: AppTheme.textMid,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 132,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: AppTheme.card(radius: AppTheme.rMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.speed_rounded, size: 13, color: AppTheme.tele),
                        const SizedBox(width: 5),
                        Text(
                          'PUMP FLOW',
                          style: AppTheme.body(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMid,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    GcsMonoValue(
                      value: '1.42',
                      unit: 'L/min',
                      color: AppTheme.tele,
                      fontSize: 20,
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: 0.62,
                        minHeight: 5,
                        color: AppTheme.amber,
                        backgroundColor: AppTheme.borderDim,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
