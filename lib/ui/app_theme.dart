import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// VIVID GCS — Multi-theme design system
///
/// Every colour, font, card treatment and background pattern now comes from
/// the active [GcsThemeSpec]. Screens keep calling the same static getters
/// (AppTheme.bg, AppTheme.cyan, …) so no screen logic had to change.
///
/// Switching themes: AppTheme.setTheme('navy'). The choice is persisted in
/// SharedPreferences and the whole widget tree is refreshed in place
/// (navigation stack, live links and streams are untouched).
/// ═══════════════════════════════════════════════════════════════════════════

/// How cards/panels are rendered.
enum GcsCardStyle {
  /// Solid surface + hairline border, no shadow (classic HUD).
  flat,

  /// Subtle gradient sheen + soft drop shadow (modern / mobility style).
  soft,

  /// Translucent frosted surface over the canvas (glass style).
  glass,

  /// Near-transparent surface with crisp outline (instrument-panel style).
  outline,
}

/// Pattern painted behind every screen.
enum GcsBackdrop { grid, waves, dots, hatch, scan, plain }

/// A complete visual theme. Purely presentational data.
class GcsThemeSpec {
  final String id;
  final String name;
  final String tagline;
  final bool isLight;

  // Surfaces
  final Color bg, bgPanel, bgCard, bgRaised, bgPanelHover, bgCardHover;
  // Text
  final Color textHi, textMid, textLo;
  // Borders
  final Color borderDim, borderMid;
  // Accents
  final Color primary; // exposed as AppTheme.cyan for backwards compat.
  final Color tele; // live telemetry readout colour
  final Color green, amber, red, orange;

  // Type
  final String bodyFont, monoFont, displayFont;

  // Effects
  final GcsCardStyle cardStyle;
  final GcsBackdrop backdrop;
  final List<Color>? canvas; // optional explicit canvas gradient
  final List<Color>? cardSheen; // optional explicit card gradient

  const GcsThemeSpec({
    required this.id,
    required this.name,
    required this.tagline,
    required this.isLight,
    required this.bg,
    required this.bgPanel,
    required this.bgCard,
    required this.bgRaised,
    required this.bgPanelHover,
    required this.bgCardHover,
    required this.textHi,
    required this.textMid,
    required this.textLo,
    required this.borderDim,
    required this.borderMid,
    required this.primary,
    required this.tele,
    required this.green,
    required this.amber,
    required this.red,
    required this.orange,
    required this.bodyFont,
    required this.monoFont,
    required this.displayFont,
    required this.cardStyle,
    required this.backdrop,
    this.canvas,
    this.cardSheen,
  });
}

/// ── Theme catalogue ─────────────────────────────────────────────────────────
/// Order = order shown in Settings. First entry is the default.
class GcsThemes {
  /// 1 · Original tactical HUD (default).
  static const tactical = GcsThemeSpec(
    id: 'tactical',
    name: 'Tactical Dark',
    tagline: 'Original HUD · grid · mono type',
    isLight: false,
    bg: Color(0xFF080B0F),
    bgPanel: Color(0xFF0D1117),
    bgCard: Color(0xFF111820),
    bgRaised: Color(0xFF16202E),
    bgPanelHover: Color(0xFF1A1D24),
    bgCardHover: Color(0xFF22262E),
    textHi: Color(0xFFECF2FF),
    textMid: Color(0xFF7A8FA8),
    textLo: Color(0xFF4A5F76),
    borderDim: Color(0xFF1E2D40),
    borderMid: Color(0xFF253547),
    primary: Color(0xFF00D9FF),
    tele: Color(0xFF00D9FF),
    green: Color(0xFF00E676),
    amber: Color(0xFFFFC107),
    red: Color(0xFFFF3D57),
    orange: Color(0xFFFF6B2B),
    bodyFont: 'JetBrains Mono',
    monoFont: 'JetBrains Mono',
    displayFont: 'Barlow Condensed',
    cardStyle: GcsCardStyle.flat,
    backdrop: GcsBackdrop.grid,
    canvas: [Color(0xFF080B0F), Color(0xFF080B0F)],
  );

  /// 2 · Light.
  static const daylight = GcsThemeSpec(
    id: 'daylight',
    name: 'Daylight',
    tagline: 'Clean light · for bright sites',
    isLight: true,
    bg: Color(0xFFF2F4F7),
    bgPanel: Color(0xFFFFFFFF),
    bgCard: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFE8ECF1),
    bgPanelHover: Color(0xFFF2F4F7),
    bgCardHover: Color(0xFFE8ECF1),
    textHi: Color(0xFF0F172A),
    textMid: Color(0xFF475569),
    textLo: Color(0xFF8A97AB),
    borderDim: Color(0xFFE2E8F0),
    borderMid: Color(0xFFCBD5E1),
    primary: Color(0xFF0369A1),
    tele: Color(0xFF0F766E),
    green: Color(0xFF059669),
    amber: Color(0xFFD97706),
    red: Color(0xFFDC2626),
    orange: Color(0xFFEA580C),
    bodyFont: 'Manrope',
    monoFont: 'IBM Plex Mono',
    displayFont: 'Outfit',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.plain,
    canvas: [Color(0xFFF8FAFC), Color(0xFFEEF1F5)],
    cardSheen: [Color(0xFFFFFFFF), Color(0xFFF8F9FB)],
  );

  /// 3 · Midnight Navy (the refresh) — telemetry now neon mint so it no
  /// longer blends into the navy canvas.
  static const navy = GcsThemeSpec(
    id: 'navy',
    name: 'Midnight Navy',
    tagline: 'Navy · gold progress · mint telemetry',
    isLight: false,
    bg: Color(0xFF0E1640),
    bgPanel: Color(0xFF131C4B),
    bgCard: Color(0xFF1C2758),
    bgRaised: Color(0xFF253267),
    bgPanelHover: Color(0xFF1A2453),
    bgCardHover: Color(0xFF2A386F),
    textHi: Color(0xFFF5F7FF),
    textMid: Color(0xFFAAB4DA),
    textLo: Color(0xFF6E7BAD),
    borderDim: Color(0xFF2A3669),
    borderMid: Color(0xFF36447D),
    primary: Color(0xFF38C8F2),
    tele: Color(0xFF4DF5C4),
    green: Color(0xFF2FD47C),
    amber: Color(0xFFF6B42C),
    red: Color(0xFFFF5C72),
    orange: Color(0xFFF7773C),
    bodyFont: 'Manrope',
    monoFont: 'JetBrains Mono',
    displayFont: 'Outfit',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.waves,
    canvas: [Color(0xFF16205A), Color(0xFF0E1640), Color(0xFF0B1235)],
    cardSheen: [Color(0xFF212D61), Color(0xFF1A2453)],
  );

  /// 4 · Graphite Glass — monochrome translucent, dot-matrix canvas
  /// (inspired by the "Translucent" launcher style).
  static const graphite = GcsThemeSpec(
    id: 'graphite',
    name: 'Graphite Glass',
    tagline: 'Monochrome · frosted glass · dot matrix',
    isLight: false,
    bg: Color(0xFF0B0B0C),
    bgPanel: Color(0xFF141415),
    bgCard: Color(0xFF1A1A1C),
    bgRaised: Color(0xFF242426),
    bgPanelHover: Color(0xFF1C1C1E),
    bgCardHover: Color(0xFF2A2A2D),
    textHi: Color(0xFFF2F2F2),
    textMid: Color(0xFFA3A3A8),
    textLo: Color(0xFF6B6B71),
    borderDim: Color(0xFF29292C),
    borderMid: Color(0xFF39393D),
    primary: Color(0xFFEDEDED),
    tele: Color(0xFF8CF4FF),
    green: Color(0xFF5CF29A),
    amber: Color(0xFFFFC94D),
    red: Color(0xFFFF4040),
    orange: Color(0xFFFF7A45),
    bodyFont: 'Space Grotesk',
    monoFont: 'Space Mono',
    displayFont: 'Space Grotesk',
    cardStyle: GcsCardStyle.glass,
    backdrop: GcsBackdrop.dots,
    canvas: [Color(0xFF151517), Color(0xFF0B0B0C), Color(0xFF070707)],
  );

  /// 5 · Carbon Lime — olive carbon with a neon lime signal colour
  /// (inspired by the "Dynamic" green palette).
  static const carbonLime = GcsThemeSpec(
    id: 'carbon_lime',
    name: 'Carbon Lime',
    tagline: 'Olive carbon · neon lime signal',
    isLight: false,
    bg: Color(0xFF0D1108),
    bgPanel: Color(0xFF13190C),
    bgCard: Color(0xFF1A2211),
    bgRaised: Color(0xFF243018),
    bgPanelHover: Color(0xFF182010),
    bgCardHover: Color(0xFF2A371C),
    textHi: Color(0xFFF0F6E4),
    textMid: Color(0xFFA9B590),
    textLo: Color(0xFF687356),
    borderDim: Color(0xFF28331C),
    borderMid: Color(0xFF364428),
    primary: Color(0xFFB4E83A),
    tele: Color(0xFFDDFF70),
    green: Color(0xFF4FE38F),
    amber: Color(0xFFFFC23D),
    red: Color(0xFFFF5A5A),
    orange: Color(0xFFFF8A3D),
    bodyFont: 'Exo 2',
    monoFont: 'Chakra Petch',
    displayFont: 'Chakra Petch',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.hatch,
    canvas: [Color(0xFF151C0C), Color(0xFF0D1108), Color(0xFF090C05)],
    cardSheen: [Color(0xFF1F2914), Color(0xFF182010)],
  );

  /// 6 · Obsidian Amber — warm instrument panel, outlined cards.
  static const amber = GcsThemeSpec(
    id: 'obsidian_amber',
    name: 'Obsidian Amber',
    tagline: 'Warm black · amber instruments',
    isLight: false,
    bg: Color(0xFF0D0B09),
    bgPanel: Color(0xFF14110E),
    bgCard: Color(0xFF1B1713),
    bgRaised: Color(0xFF25201A),
    bgPanelHover: Color(0xFF191511),
    bgCardHover: Color(0xFF2B251E),
    textHi: Color(0xFFF7F0E6),
    textMid: Color(0xFFB6A996),
    textLo: Color(0xFF746856),
    borderDim: Color(0xFF2C261E),
    borderMid: Color(0xFF3B3328),
    primary: Color(0xFFFFB224),
    tele: Color(0xFFFFE19A),
    green: Color(0xFF7BE3A4),
    amber: Color(0xFFFF9A2E),
    red: Color(0xFFFF4D5E),
    orange: Color(0xFFFF6B3D),
    bodyFont: 'IBM Plex Sans',
    monoFont: 'IBM Plex Mono',
    displayFont: 'Barlow Condensed',
    cardStyle: GcsCardStyle.outline,
    backdrop: GcsBackdrop.grid,
    canvas: [Color(0xFF15110C), Color(0xFF0D0B09), Color(0xFF080706)],
  );

  /// 7 · Arctic Steel — cool slate, teal signal, glass cards.
  static const steel = GcsThemeSpec(
    id: 'arctic_steel',
    name: 'Arctic Steel',
    tagline: 'Cool slate · teal signal · glass',
    isLight: false,
    bg: Color(0xFF0A1013),
    bgPanel: Color(0xFF0F171B),
    bgCard: Color(0xFF142026),
    bgRaised: Color(0xFF1B2A31),
    bgPanelHover: Color(0xFF131D22),
    bgCardHover: Color(0xFF203139),
    textHi: Color(0xFFE9F2F5),
    textMid: Color(0xFF94A8B0),
    textLo: Color(0xFF586B73),
    borderDim: Color(0xFF203039),
    borderMid: Color(0xFF2C3F49),
    primary: Color(0xFF1FE0C4),
    tele: Color(0xFFB3F0FF),
    green: Color(0xFF52E58E),
    amber: Color(0xFFFFC44D),
    red: Color(0xFFFF5468),
    orange: Color(0xFFFF8248),
    bodyFont: 'Inter',
    monoFont: 'JetBrains Mono',
    displayFont: 'Saira Semi Condensed',
    cardStyle: GcsCardStyle.glass,
    backdrop: GcsBackdrop.scan,
    canvas: [Color(0xFF12202A), Color(0xFF0A1013), Color(0xFF070B0D)],
  );

  /// 8 · Ultraviolet — deep violet with restrained neon pink/violet.
  static const violet = GcsThemeSpec(
    id: 'ultraviolet',
    name: 'Ultraviolet',
    tagline: 'Deep violet · neon pink readouts',
    isLight: false,
    bg: Color(0xFF0E0B16),
    bgPanel: Color(0xFF14101E),
    bgCard: Color(0xFF1B1628),
    bgRaised: Color(0xFF251E36),
    bgPanelHover: Color(0xFF181325),
    bgCardHover: Color(0xFF2B2340),
    textHi: Color(0xFFF3EFFF),
    textMid: Color(0xFFAEA4CA),
    textLo: Color(0xFF6D6589),
    borderDim: Color(0xFF29223F),
    borderMid: Color(0xFF372E51),
    primary: Color(0xFFB794FF),
    tele: Color(0xFFFF8AD8),
    green: Color(0xFF5BE7A9),
    amber: Color(0xFFFFC857),
    red: Color(0xFFFF5C7A),
    orange: Color(0xFFFF8A5C),
    bodyFont: 'Manrope',
    monoFont: 'Space Mono',
    displayFont: 'Outfit',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.waves,
    canvas: [Color(0xFF1A1230), Color(0xFF0E0B16), Color(0xFF09070F)],
    cardSheen: [Color(0xFF211A31), Color(0xFF191424)],
  );

  // ── BRIGHT THEMES ─────────────────────────────────────────────────────────
  // Light canvases with one confident, slightly-neon signal colour. Accent
  // tones are deepened so text drawn in them stays readable on white.

  /// Porcelain Mint — cool porcelain white, mint signal, dot field.
  static const porcelain = GcsThemeSpec(
    id: 'porcelain_mint',
    name: 'Porcelain Mint',
    tagline: 'Porcelain white · mint signal',
    isLight: true,
    bg: Color(0xFFF3F7F6),
    bgPanel: Color(0xFFFFFFFF),
    bgCard: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFE6EFEC),
    bgPanelHover: Color(0xFFF0F5F3),
    bgCardHover: Color(0xFFE0EAE7),
    textHi: Color(0xFF0E1A17),
    textMid: Color(0xFF4A5E58),
    textLo: Color(0xFF82978F),
    borderDim: Color(0xFFDCE7E3),
    borderMid: Color(0xFFC5D5D0),
    primary: Color(0xFF008A71),
    tele: Color(0xFF0A7FBF),
    green: Color(0xFF16A34A),
    amber: Color(0xFFBF7A00),
    red: Color(0xFFE02D3C),
    orange: Color(0xFFE8590C),
    bodyFont: 'Plus Jakarta Sans',
    monoFont: 'DM Mono',
    displayFont: 'Plus Jakarta Sans',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.dots,
    canvas: [Color(0xFFF8FBFA), Color(0xFFEDF4F2)],
    cardSheen: [Color(0xFFFFFFFF), Color(0xFFF7FBFA)],
  );

  /// Sky Glass — frosted white panels over a soft sky gradient.
  static const skyGlass = GcsThemeSpec(
    id: 'sky_glass',
    name: 'Sky Glass',
    tagline: 'Frosted white · electric blue',
    isLight: true,
    bg: Color(0xFFEAF2FD),
    bgPanel: Color(0xFFF8FBFF),
    bgCard: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFDDE8F8),
    bgPanelHover: Color(0xFFEFF5FE),
    bgCardHover: Color(0xFFD6E3F6),
    textHi: Color(0xFF0B1A33),
    textMid: Color(0xFF465A7A),
    textLo: Color(0xFF8396B5),
    borderDim: Color(0xFFD5E2F4),
    borderMid: Color(0xFFBCCDE8),
    primary: Color(0xFF2563EB),
    tele: Color(0xFF0891B2),
    green: Color(0xFF059669),
    amber: Color(0xFFD97706),
    red: Color(0xFFDC2626),
    orange: Color(0xFFEA580C),
    bodyFont: 'Inter',
    monoFont: 'JetBrains Mono',
    displayFont: 'Outfit',
    cardStyle: GcsCardStyle.glass,
    backdrop: GcsBackdrop.waves,
    canvas: [Color(0xFFDCEAFF), Color(0xFFEAF2FD), Color(0xFFF6F9FF)],
  );

  /// Sandstone — warm paper tones, burnt-orange instruments.
  static const sandstone = GcsThemeSpec(
    id: 'sandstone',
    name: 'Sandstone',
    tagline: 'Warm paper · burnt-orange instruments',
    isLight: true,
    bg: Color(0xFFF5EFE6),
    bgPanel: Color(0xFFFFFCF7),
    bgCard: Color(0xFFFFFCF7),
    bgRaised: Color(0xFFEDE4D6),
    bgPanelHover: Color(0xFFF8F3EB),
    bgCardHover: Color(0xFFE7DCCB),
    textHi: Color(0xFF2A2118),
    textMid: Color(0xFF6B5D4C),
    textLo: Color(0xFF9F907C),
    borderDim: Color(0xFFE6DCCD),
    borderMid: Color(0xFFD3C4AE),
    primary: Color(0xFFC2510F),
    tele: Color(0xFF0F766E),
    green: Color(0xFF2F855A),
    amber: Color(0xFFB7791F),
    red: Color(0xFFC53030),
    orange: Color(0xFFDD6B20),
    bodyFont: 'IBM Plex Sans',
    monoFont: 'IBM Plex Mono',
    displayFont: 'Barlow Condensed',
    cardStyle: GcsCardStyle.outline,
    backdrop: GcsBackdrop.grid,
    canvas: [Color(0xFFF8F3EB), Color(0xFFF1E9DD)],
  );

  /// Lavender Mist — soft lilac canvas, violet + magenta signal.
  static const lavender = GcsThemeSpec(
    id: 'lavender_mist',
    name: 'Lavender Mist',
    tagline: 'Soft lilac · violet and magenta',
    isLight: true,
    bg: Color(0xFFF4F1FB),
    bgPanel: Color(0xFFFFFFFF),
    bgCard: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFEAE4F7),
    bgPanelHover: Color(0xFFF1EDFA),
    bgCardHover: Color(0xFFE3DBF4),
    textHi: Color(0xFF1E1533),
    textMid: Color(0xFF5B4E7A),
    textLo: Color(0xFF978CB4),
    borderDim: Color(0xFFE4DDF3),
    borderMid: Color(0xFFD0C5EA),
    primary: Color(0xFF7C3AED),
    tele: Color(0xFFD02679),
    green: Color(0xFF059669),
    amber: Color(0xFFD97706),
    red: Color(0xFFE11D48),
    orange: Color(0xFFEA580C),
    bodyFont: 'Manrope',
    monoFont: 'Space Mono',
    displayFont: 'Outfit',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.waves,
    canvas: [Color(0xFFEDE6FB), Color(0xFFF4F1FB), Color(0xFFFAF8FE)],
    cardSheen: [Color(0xFFFFFFFF), Color(0xFFFAF8FF)],
  );

  /// Coral Reef — warm blush canvas, coral signal, teal readouts.
  static const coral = GcsThemeSpec(
    id: 'coral_reef',
    name: 'Coral Reef',
    tagline: 'Blush white · coral and teal',
    isLight: true,
    bg: Color(0xFFFFF5F2),
    bgPanel: Color(0xFFFFFFFF),
    bgCard: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFFBE6E0),
    bgPanelHover: Color(0xFFFFF0EC),
    bgCardHover: Color(0xFFF8DED6),
    textHi: Color(0xFF2B1715),
    textMid: Color(0xFF6E4F4A),
    textLo: Color(0xFFA88A84),
    borderDim: Color(0xFFF5DDD6),
    borderMid: Color(0xFFE9C6BC),
    primary: Color(0xFFD9434F),
    tele: Color(0xFF0B8A82),
    green: Color(0xFF15803D),
    amber: Color(0xFFC77700),
    red: Color(0xFFB91C1C),
    orange: Color(0xFFE2620F),
    bodyFont: 'DM Sans',
    monoFont: 'DM Mono',
    displayFont: 'Outfit',
    cardStyle: GcsCardStyle.soft,
    backdrop: GcsBackdrop.plain,
    canvas: [Color(0xFFFFEDE7), Color(0xFFFFF5F2), Color(0xFFFFFAF8)],
    cardSheen: [Color(0xFFFFFFFF), Color(0xFFFFF9F7)],
  );

  /// Paper Dot — off-white dot-matrix, black controls, electric-blue
  /// readouts (light counterpart of Graphite Glass).
  static const paperDot = GcsThemeSpec(
    id: 'paper_dot',
    name: 'Paper Dot',
    tagline: 'Off-white dot matrix · ink and electric blue',
    isLight: true,
    bg: Color(0xFFF2F2EF),
    bgPanel: Color(0xFFFAFAF8),
    bgCard: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFE7E7E3),
    bgPanelHover: Color(0xFFF0F0EC),
    bgCardHover: Color(0xFFE2E2DD),
    textHi: Color(0xFF111111),
    textMid: Color(0xFF55554F),
    textLo: Color(0xFF8E8E88),
    borderDim: Color(0xFFE0E0DB),
    borderMid: Color(0xFFCBCBC5),
    primary: Color(0xFF151515),
    tele: Color(0xFF0047FF),
    green: Color(0xFF12924F),
    amber: Color(0xFFC98400),
    red: Color(0xFFD92D20),
    orange: Color(0xFFE25A12),
    bodyFont: 'Space Grotesk',
    monoFont: 'Space Mono',
    displayFont: 'Space Grotesk',
    cardStyle: GcsCardStyle.glass,
    backdrop: GcsBackdrop.dots,
    canvas: [Color(0xFFF7F7F4), Color(0xFFEDEDE9)],
  );

  static const List<GcsThemeSpec> all = [
    tactical,
    daylight,
    navy,
    graphite,
    carbonLime,
    amber,
    steel,
    violet,
    porcelain,
    skyGlass,
    sandstone,
    lavender,
    coral,
    paperDot,
  ];

  static GcsThemeSpec byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}

class AppTheme {
  static const String _prefsKey = 'ui_theme_id';

  // ── ACTIVE THEME ─────────────────────────────────────────────────────────
  static GcsThemeSpec _spec = GcsThemes.all.first;
  static GcsThemeSpec get spec => _spec;

  /// Fires whenever the theme changes (id of the new theme).
  static final ValueNotifier<String> themeId = ValueNotifier<String>(
    GcsThemes.all.first.id,
  );

  /// Kept for backwards compatibility — true when the active theme is light.
  static final ValueNotifier<bool> isLightMode = ValueNotifier<bool>(false);

  /// Call once at start-up (before runApp) to restore the saved theme.
  static void restore(SharedPreferences prefs) {
    _apply(GcsThemes.byId(prefs.getString(_prefsKey)), refreshTree: false);
  }

  /// Switch theme, persist it and refresh every visible widget.
  static Future<void> setTheme(String id) async {
    _apply(GcsThemes.byId(id));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, _spec.id);
    } catch (_) {
      // Persistence is best-effort; the theme is already applied.
    }
  }

  /// Legacy toggle: jumps between the default dark theme and Daylight.
  static void toggleTheme() {
    setTheme(_spec.isLight ? GcsThemes.all.first.id : GcsThemes.daylight.id);
  }

  static void _apply(GcsThemeSpec next, {bool refreshTree = true}) {
    _spec = next;
    isLightMode.value = next.isLight;
    themeId.value = next.id;
    if (refreshTree) _refreshAllWidgets();
  }

  /// Colours are read from static getters, so widgets don't depend on an
  /// InheritedWidget. Mark every element dirty so the new palette paints
  /// everywhere immediately without rebuilding the navigator or state.
  static void _refreshAllWidgets() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final root = WidgetsBinding.instance.rootElement;
      if (root == null) return;
      void mark(Element e) {
        e.markNeedsBuild();
        e.visitChildren(mark);
      }

      root.visitChildren(mark);
    });
  }

  // ── HELPERS ──
  static double adaptive(BuildContext context, double mobile, double desktop) {
    return MediaQuery.of(context).size.width >= 600 ? desktop : mobile;
  }

  static double screenPad(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600 ? 32.0 : 16.0;
  }

  // ── SURFACES ─────────────────────────────────────────────────────────────
  static Color get bg => _spec.bg;
  static Color get bgPanel => _spec.bgPanel;
  static Color get bgCard => _spec.bgCard;
  static Color get bgRaised => _spec.bgRaised;
  static Color get bgPanelHover => _spec.bgPanelHover;
  static Color get bgCardHover => _spec.bgCardHover;

  // ── TEXT ─────────────────────────────────────────────────────────────────
  static Color get textHi => _spec.textHi;
  static Color get textMid => _spec.textMid;
  static Color get textLo => _spec.textLo;

  // ── BORDERS ──────────────────────────────────────────────────────────────
  static Color get borderDim => _spec.borderDim;
  static Color get borderMid => _spec.borderMid;

  // ── ACCENTS ──────────────────────────────────────────────────────────────
  /// Primary brand accent of the active theme (name kept for compatibility).
  static Color get cyan => _spec.primary;
  static Color get cyanFaint => cyan.withOpacity(0.12);
  static Color get cyanGlow => cyan.withOpacity(0.18);

  /// Live telemetry readout colour — chosen per theme to stand out from the
  /// canvas (e.g. neon mint on Midnight Navy).
  static Color get tele => _spec.tele;

  static Color get green => _spec.green;
  static Color get greenGlow => green.withOpacity(0.15);
  static Color get amber => _spec.amber;
  static Color get red => _spec.red;
  static Color get orange => _spec.orange;
  static Color get orangeGlow => orange.withOpacity(0.15);

  /// Readable foreground for any filled accent colour.
  static Color on(Color fill) =>
      fill.computeLuminance() > 0.40 ? const Color(0xFF0B0B0C) : Colors.white;

  /// Foreground to use on a filled primary-coloured surface.
  static Color get onPrimary => on(cyan);

  // ── SHAPE TOKENS ─────────────────────────────────────────────────────────
  static const double rXs = 8;
  static const double rSm = 12;
  static const double rMd = 16;
  static const double rLg = 20;
  static const double rXl = 28;

  // ── TYPOGRAPHY ───────────────────────────────────────────────────────────
  static TextStyle _font(
    String family, {
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    TextBaseline? textBaseline,
    double? height,
    Locale? locale,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) {
    return GoogleFonts.getFont(
      family,
      textStyle: textStyle,
      color: color,
      backgroundColor: backgroundColor,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      textBaseline: textBaseline,
      height: height,
      locale: locale,
      foreground: foreground,
      background: background,
      shadows: shadows,
      fontFeatures: fontFeatures,
      decoration: decoration,
      decorationColor: decorationColor,
      decorationStyle: decorationStyle,
      decorationThickness: decorationThickness,
    );
  }

  /// Body / UI text in the active theme's font.
  static TextStyle body({
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    TextBaseline? textBaseline,
    double? height,
    Locale? locale,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) => _font(
    _spec.bodyFont,
    textStyle: textStyle,
    color: color,
    backgroundColor: backgroundColor,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
    textBaseline: textBaseline,
    height: height,
    locale: locale,
    foreground: foreground,
    background: background,
    shadows: shadows,
    fontFeatures: fontFeatures,
    decoration: decoration,
    decorationColor: decorationColor,
    decorationStyle: decorationStyle,
    decorationThickness: decorationThickness,
  );

  /// Data / readout text (telemetry values, codes, IDs).
  static TextStyle mono({
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    TextBaseline? textBaseline,
    double? height,
    Locale? locale,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) => _font(
    _spec.monoFont,
    textStyle: textStyle,
    color: color,
    backgroundColor: backgroundColor,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
    textBaseline: textBaseline,
    height: height,
    locale: locale,
    foreground: foreground,
    background: background,
    shadows: shadows,
    fontFeatures: fontFeatures,
    decoration: decoration,
    decorationColor: decorationColor,
    decorationStyle: decorationStyle,
    decorationThickness: decorationThickness,
  );

  /// Headings / titles.
  static TextStyle display({
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    TextBaseline? textBaseline,
    double? height,
    Locale? locale,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) => _font(
    _spec.displayFont,
    textStyle: textStyle,
    color: color,
    backgroundColor: backgroundColor,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
    textBaseline: textBaseline,
    height: height,
    locale: locale,
    foreground: foreground,
    background: background,
    shadows: shadows,
    fontFeatures: fontFeatures,
    decoration: decoration,
    decorationColor: decorationColor,
    decorationStyle: decorationStyle,
    decorationThickness: decorationThickness,
  );

  // ── DECORATION HELPERS ───────────────────────────────────────────────────
  static Gradient get cardGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors:
        _spec.cardSheen ??
        [
          Color.lerp(bgCard, Colors.white, 0.04)!,
          bgCard,
        ],
  );

  static Gradient get canvasGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: _spec.canvas ?? [bg, bg],
  );

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: _spec.isLight
          ? const Color(0xFF1B2A4B).withOpacity(0.08)
          : Colors.black.withOpacity(0.28),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  static List<BoxShadow> glow(Color c, {double strength = 0.35}) =>
      _spec.cardStyle == GcsCardStyle.flat
      ? const []
      : [
          BoxShadow(
            color: c.withOpacity(_spec.isLight ? strength * 0.5 : strength),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ];

  /// Standard card decoration — rendered per the active theme's card style.
  static BoxDecoration card({
    double radius = rLg,
    Color? color,
    Color? borderColor,
    bool elevated = true,
  }) {
    final r = BorderRadius.circular(radius);
    switch (_spec.cardStyle) {
      case GcsCardStyle.flat:
        return BoxDecoration(
          color: color ?? bgCard,
          borderRadius: r,
          border: Border.all(color: borderColor ?? borderDim),
        );
      case GcsCardStyle.glass:
        return BoxDecoration(
          color:
              color ??
              (_spec.isLight
                  ? Colors.white.withOpacity(0.65)
                  : Colors.white.withOpacity(0.055)),
          borderRadius: r,
          border: Border.all(
            color:
                borderColor ??
                (_spec.isLight
                    ? Colors.white.withOpacity(0.9)
                    : Colors.white.withOpacity(0.10)),
          ),
          // On bright canvases a faint lift keeps frosted panels readable.
          boxShadow: _spec.isLight && elevated
              ? [
                  BoxShadow(
                    color: const Color(0xFF1B2A4B).withOpacity(0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        );
      case GcsCardStyle.outline:
        return BoxDecoration(
          color: color ?? bgCard.withOpacity(_spec.isLight ? 0.85 : 0.55),
          borderRadius: r,
          border: Border.all(color: borderColor ?? borderMid, width: 1.1),
        );
      case GcsCardStyle.soft:
        return BoxDecoration(
          color: color,
          gradient: color == null ? cardGradient : null,
          borderRadius: r,
          border: Border.all(color: borderColor ?? borderDim.withOpacity(0.7)),
          // Skipped on high-frequency telemetry panels to keep repaint cheap.
          boxShadow: elevated ? softShadow : null,
        );
    }
  }

  // ── MATERIAL THEME ───────────────────────────────────────────────────────
  static ThemeData get themeData {
    final light = _spec.isLight;
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(rMd),
      borderSide: BorderSide(color: borderDim),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: light ? Brightness.light : Brightness.dark,
      scaffoldBackgroundColor: bg,
      canvasColor: bgPanel,
      cardColor: bgCard,
      dividerColor: borderDim,
      colorScheme: (light ? const ColorScheme.light() : const ColorScheme.dark())
          .copyWith(
            surface: bgPanel,
            primary: cyan,
            onPrimary: onPrimary,
            secondary: amber,
            onSecondary: bg,
            tertiary: green,
            error: red,
            onSurface: textHi,
            outline: borderMid,
            outlineVariant: borderDim,
            surfaceContainerHighest: bgRaised,
          ),
      textTheme: GoogleFonts.getTextTheme(_spec.bodyFont).apply(
        bodyColor: textHi,
        displayColor: textHi,
      ),
      iconTheme: IconThemeData(color: textMid, size: 20),
      dividerTheme: DividerThemeData(color: borderDim, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: light
            ? const Color(0xFFF4F6FA)
            : bgRaised.withOpacity(0.55),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: outline,
        enabledBorder: outline,
        disabledBorder: outline.copyWith(
          borderSide: BorderSide(color: borderDim.withOpacity(0.5)),
        ),
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: cyan, width: 1.6),
        ),
        errorBorder: outline.copyWith(borderSide: BorderSide(color: red)),
        focusedErrorBorder: outline.copyWith(
          borderSide: BorderSide(color: red, width: 1.6),
        ),
        hintStyle: body(color: textLo, fontSize: 14),
        labelStyle: body(color: textMid, fontSize: 13),
        floatingLabelStyle: body(
          color: cyan,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        errorStyle: body(color: red, fontSize: 11),
        prefixIconColor: textLo,
        suffixIconColor: textLo,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cyan,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rMd),
          ),
          textStyle: body(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textHi,
          side: BorderSide(color: borderMid),
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rMd),
          ),
          textStyle: body(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cyan,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rSm),
          ),
          textStyle: body(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(rSm),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: bgPanel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rXl),
          side: BorderSide(color: borderDim),
        ),
        titleTextStyle: display(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textHi,
        ),
        contentTextStyle: body(fontSize: 14, color: textMid),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: bgPanel,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: bgPanel,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(rXl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: light ? const Color(0xFF111827) : bgRaised,
        contentTextStyle: body(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        actionTextColor: amber,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rMd),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: bgPanel,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rMd),
          side: BorderSide(color: borderDim),
        ),
        textStyle: body(fontSize: 13, color: textHi),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: body(fontSize: 14, color: textHi),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(bgPanel),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(rMd)),
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: light ? const Color(0xFF111827) : bgRaised,
          borderRadius: BorderRadius.circular(rXs),
        ),
        textStyle: body(fontSize: 11, color: Colors.white),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: amber,
        linearTrackColor: borderDim,
        circularTrackColor: borderDim,
        linearMinHeight: 6,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: amber,
        inactiveTrackColor: borderDim,
        thumbColor: Colors.white,
        overlayColor: amber.withOpacity(0.15),
        trackHeight: 6,
        valueIndicatorColor: bgRaised,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : textMid,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? green : bgRaised,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.transparent
              : borderMid,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cyan : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(onPrimary),
        side: BorderSide(color: borderMid, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? cyan : textLo,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: bgRaised,
        selectedColor: cyanFaint,
        side: BorderSide(color: borderDim),
        shape: const StadiumBorder(),
        labelStyle: body(fontSize: 12, color: textHi),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(borderMid),
        radius: const Radius.circular(99),
        thickness: const WidgetStatePropertyAll(4),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: textMid,
        textColor: textHi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(rSm)),
      ),
    );
  }
}
