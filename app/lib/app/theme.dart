import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Appearance chosen in Settings.
///
/// * [system]  follows the OS brightness (clean light / neutral dark).
/// * [light]   clean, white and neutral grey.
/// * [dark]    pure neutral dark (no blue tint), OLED friendly.
/// * [vincere] the classic VincereHandball midnight-navy identity.
enum AppearanceStyle { system, light, dark, vincere }

/// Colours that Material's [ColorScheme] has no slot for: the app background gradient and the
/// "hero" cards (role menu, YouTube entry, camera panel) that always carry light-on-dark content.
///
/// Every screen reads these from the active theme instead of hard-coding blues, so the three
/// appearances stay coherent.
@immutable
class VincerePalette extends ThemeExtension<VincerePalette> {
  const VincerePalette({
    required this.backgroundColors,
    required this.heroColors,
    required this.heroBorder,
    required this.heroSurface,
    required this.onHero,
    required this.onHeroMuted,
    this.success = const Color(0xFF1E9E5A),
    this.danger = const Color(0xFFD64545),
    this.favorite = const Color(0xFFE0A100),
    this.warn = const Color(0xFFB36B00),
    this.onDanger = Colors.white,
    this.scrim = const Color(0xB3000000),
    this.onScrim = Colors.white,
  });

  /// Semantic colours (good / destructive / starred) tuned per appearance for >= 4.5:1 on surfaces.
  final Color success;
  final Color danger;
  final Color favorite;

  /// Warning / limited state (amber), readable on surfaces in every appearance.
  final Color warn;

  /// Content colour on a [danger] fill (>= 4.5:1 in every appearance).
  final Color onDanger;

  /// Translucent dark fill for badges laid over thumbnails, and the content colour on top of it.
  final Color scrim;
  final Color onScrim;

  /// Top-left → bottom-right gradient painted behind every route.
  final List<Color> backgroundColors;

  /// Gradient of cards that stay dark in every appearance.
  final List<Color> heroColors;
  final Color heroBorder;

  /// Solid fill under [heroColors] / for icon wells on hero cards.
  final Color heroSurface;
  final Color onHero;
  final Color onHeroMuted;

  @override
  VincerePalette copyWith({
    List<Color>? backgroundColors,
    List<Color>? heroColors,
    Color? heroBorder,
    Color? heroSurface,
    Color? onHero,
    Color? onHeroMuted,
    Color? success,
    Color? danger,
    Color? favorite,
    Color? warn,
    Color? onDanger,
    Color? scrim,
    Color? onScrim,
  }) =>
      VincerePalette(
        backgroundColors: backgroundColors ?? this.backgroundColors,
        heroColors: heroColors ?? this.heroColors,
        heroBorder: heroBorder ?? this.heroBorder,
        heroSurface: heroSurface ?? this.heroSurface,
        onHero: onHero ?? this.onHero,
        onHeroMuted: onHeroMuted ?? this.onHeroMuted,
        success: success ?? this.success,
        danger: danger ?? this.danger,
        favorite: favorite ?? this.favorite,
        warn: warn ?? this.warn,
        onDanger: onDanger ?? this.onDanger,
        scrim: scrim ?? this.scrim,
        onScrim: onScrim ?? this.onScrim,
      );

  @override
  VincerePalette lerp(ThemeExtension<VincerePalette>? other, double t) {
    if (other is! VincerePalette) return this;
    List<Color> mix(List<Color> a, List<Color> b) => [
          for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i < b.length ? i : b.length - 1], t)!,
        ];
    return VincerePalette(
      backgroundColors: mix(backgroundColors, other.backgroundColors),
      heroColors: mix(heroColors, other.heroColors),
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      favorite: Color.lerp(favorite, other.favorite, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      onScrim: Color.lerp(onScrim, other.onScrim, t)!,
    );
  }

  /// The palette of [context]'s theme; falls back to the classic navy one (e.g. in bare tests).
  static VincerePalette of(BuildContext context) =>
      Theme.of(context).extension<VincerePalette>() ?? AppTheme.vincere().extension<VincerePalette>()!;
}

/// VincereHandball visual identity. Three fully specified appearances share one builder so that
/// cards, inputs, dialogs and text keep the same contrast rules everywhere.
abstract final class AppTheme {
  /// Corner radii: cards / grouped surfaces and interactive controls.
  static const double radiusCard = 12;
  static const double radiusControl = 12;

  /// Spacing scale.
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;

  static const _cyan = Color(0xFF25C3E8);
  static const _cyanLight = Color(0xFF0B6E94);

  /// Suggested accent colours (the picker also accepts any custom colour).
  static const accentPresets = <Color>[
    Color(0xFF25C3E8),
    Color(0xFF3B82F6),
    Color(0xFF6366F1),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFEAB308),
    Color(0xFF22C55E),
    Color(0xFF14B8A6),
  ];

  /// Clean light theme. [accent] replaces the brand cyan when given.
  static ThemeData light({Color? accent}) => _build(_Kind.light, accent);

  /// Pure neutral dark theme.
  static ThemeData dark({Color? accent}) => _build(_Kind.dark, accent);

  /// Classic midnight-navy Vincere theme.
  static ThemeData vincere({Color? accent}) => _build(_Kind.vincere, accent);

  /// Theme for an [AppearanceStyle] resolved against the OS brightness.
  static ThemeData forStyle(AppearanceStyle style, Brightness system, {Color? accent}) => switch (style) {
        AppearanceStyle.light => light(accent: accent),
        AppearanceStyle.dark => dark(accent: accent),
        AppearanceStyle.vincere => vincere(accent: accent),
        AppearanceStyle.system => system == Brightness.dark ? dark(accent: accent) : light(accent: accent),
      };

  static double _contrast(Color a, Color b) {
    final (la, lb) = (a.computeLuminance(), b.computeLuminance());
    return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
  }

  /// Moves [color]'s lightness until it reads at least 4.5:1 on [background].
  static Color _readable(Color color, Color background, Brightness brightness) {
    var hsl = HSLColor.fromColor(color);
    final step = brightness == Brightness.dark ? 0.02 : -0.02;
    for (var i = 0; i < 50 && _contrast(hsl.toColor(), background) < 4.5; i++) {
      hsl = hsl.withLightness((hsl.lightness + step).clamp(0.0, 1.0));
    }
    return hsl.toColor();
  }

  static double _worstContrast(Color c, List<Color> backgrounds) =>
      backgrounds.map((b) => _contrast(c, b)).reduce(math.min);

  /// Like [_readable] but guarantees 4.5:1 against every colour in [backgrounds].
  static Color _readableOnAll(Color color, List<Color> backgrounds, Brightness brightness) {
    var hsl = HSLColor.fromColor(color);
    final step = brightness == Brightness.dark ? 0.02 : -0.02;
    for (var i = 0; i < 50 && _worstContrast(hsl.toColor(), backgrounds) < 4.5; i++) {
      hsl = hsl.withLightness((hsl.lightness + step).clamp(0.0, 1.0));
    }
    return hsl.toColor();
  }

  /// [color] adjusted (lightness only) so it reads at least 4.5:1 on [background]; used for accents
  /// that must sit on cards whose brightness differs from the theme's (e.g. the dark camera panel).
  static Color readableOn(Color background, Color color) => _readable(
        color,
        background,
        background.computeLuminance() < 0.4 ? Brightness.dark : Brightness.light,
      );

  /// White or near-black, whichever contrasts more with [background].
  static Color _on(Color background, {Color dark = const Color(0xFF0B1118)}) =>
      _contrast(Colors.white, background) >= _contrast(dark, background) ? Colors.white : dark;

  /// Unified secondary button (OutlinedButton keeps its API but renders tonal: no border).
  static ButtonStyle _tonalButtonStyle(_Spec s, Color base, bool isDark, Brightness brightness, Size minimumSize) {
    final fill = base.withValues(alpha: isDark ? 0.18 : 0.12);
    // The button can sit on any surface tier: the text must read >= 4.5:1 on the worst blend.
    final blends = <Color>[
      for (final c in s.tonalSurfaces) Color.alphaBlend(fill, c),
    ];
    var fg = _readableOnAll(base, blends, brightness);
    if (_worstContrast(fg, blends) < 4.5) fg = _readableOnAll(s.onSurface, blends, brightness);
    final disabledFg = s.onSurface.withValues(alpha: 0.38);
    return ButtonStyle(
      minimumSize: WidgetStatePropertyAll(minimumSize),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(radiusControl))),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.1)),
      backgroundColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.disabled) ? s.containerHighest : fill,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.disabled) ? disabledFg : fg,
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (st) => st.contains(WidgetState.disabled) ? disabledFg : fg,
      ),
      overlayColor: WidgetStateProperty.resolveWith((st) {
        if (st.contains(WidgetState.pressed)) return fg.withValues(alpha: 0.14);
        if (st.contains(WidgetState.hovered) || st.contains(WidgetState.focused)) return fg.withValues(alpha: 0.08);
        return null;
      }),
    );
  }

  static ThemeData _build(_Kind kind, Color? customAccent) {
    final isDark = kind != _Kind.light;
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final s = _Spec.of(kind);

    final base = customAccent == null
        ? (isDark ? _cyan : _cyanLight)
        : _readable(customAccent, s.surface, brightness);
    final onBase = customAccent == null
        ? (isDark ? const Color(0xFF00141B) : Colors.white)
        : _on(base);

    final scheme = ColorScheme.fromSeed(
      seedColor: base,
      brightness: brightness,
      contrastLevel: 1,
    ).copyWith(
      primary: base,
      onPrimary: onBase,
      secondary: isDark ? const Color(0xFFBD48CF) : const Color(0xFF982EAA),
      onSecondary: isDark ? const Color(0xFF1A0820) : Colors.white,
      // Tertiary is also used for small status labels on light surfaces, so it must be darker
      // than the decorative violet used in dark mode.
      tertiary: isDark ? const Color(0xFF8878F8) : const Color(0xFF5B4AB5),
      onTertiary: isDark ? const Color(0xFF100E28) : Colors.white,
      surface: s.surface,
      onSurface: s.onSurface,
      onSurfaceVariant: s.onSurfaceVariant,
      outline: s.outline,
      outlineVariant: s.outlineVariant,
      surfaceContainerLowest: s.containerLowest,
      surfaceContainerLow: s.containerLow,
      surfaceContainer: s.container,
      surfaceContainerHigh: s.containerHigh,
      surfaceContainerHighest: s.containerHighest,
      // Tonal chips / selected segments: a faint wash of the accent over the container colour,
      // with text that always keeps contrast (onXContainer derived from the container).
      primaryContainer: Color.alphaBlend(base.withValues(alpha: s.accentWash), s.containerHigh),
      secondaryContainer: Color.alphaBlend(base.withValues(alpha: s.accentWash), s.containerHigh),
    );
    final primaryContainer = scheme.primaryContainer;
    final secondaryContainer = scheme.secondaryContainer;
    final themed = scheme.copyWith(
      onPrimaryContainer: _on(primaryContainer, dark: s.onSurface),
      onSecondaryContainer: _on(secondaryContainer, dark: s.onSurface),
    );

    const primarySize = Size(64, 56);
    final textTheme = ThemeData(brightness: brightness).textTheme.apply(
          bodyColor: s.onSurface,
          displayColor: s.onSurface,
        );

    final palette = VincerePalette(
      backgroundColors: s.background,
      heroColors: s.hero,
      heroBorder: s.heroBorder,
      heroSurface: s.heroSurface,
      onHero: const Color(0xFFF2F6FA),
      onHeroMuted: const Color(0xFFC3CEDA),
      success: isDark ? const Color(0xFF3DDC84) : const Color(0xFF16803C),
      danger: isDark ? const Color(0xFFFF6B6B) : const Color(0xFFC62828),
      favorite: isDark ? const Color(0xFFFFC53D) : const Color(0xFF8F5400),
      warn: isDark ? const Color(0xFFFFB454) : const Color(0xFF9A5B00),
      onDanger: isDark ? const Color(0xFF1A0707) : Colors.white,
      scrim: const Color(0xB3000000),
      onScrim: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Roboto',
      colorScheme: themed,
      textTheme: textTheme,
      extensions: [palette],
      // Routes are painted over the app-wide gradient (see VincereHandballApp).
      scaffoldBackgroundColor: Colors.transparent,
      cardTheme: CardThemeData(
        color: s.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: s.cardBorder),
        ),
      ),
      canvasColor: s.surface,
      dividerColor: s.divider,
      dividerTheme: DividerThemeData(color: s.divider, space: 1, thickness: 1),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: s.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: 'Roboto', fontSize: 20, fontWeight: FontWeight.w600, color: s.onSurface),
        // Transparent bars sit on the gradient: status-bar icons must contrast with *it*.
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.containerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.containerHigh,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: s.outline.withValues(alpha: .6),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: s.containerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      listTileTheme: ListTileThemeData(iconColor: s.onSurfaceVariant, textColor: s.onSurface),
      chipTheme: ChipThemeData(side: BorderSide(color: s.outlineVariant)),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: primarySize,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: primarySize,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _tonalButtonStyle(s, base, isDark, brightness, primarySize)),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.inputFill,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: s.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: base, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: s.snackBar,
        contentTextStyle: const TextStyle(color: Colors.white),
        actionTextColor: const Color(0xFF7FDFF5),
      ),
    );
  }
}

enum _Kind { light, dark, vincere }

/// Raw colour table of one appearance (contrast ratios checked in settings_providers_test).
class _Spec {
  const _Spec({
    required this.background,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.containerLowest,
    required this.containerLow,
    required this.container,
    required this.containerHigh,
    required this.containerHighest,
    required this.card,
    required this.cardBorder,
    required this.divider,
    required this.inputFill,
    required this.snackBar,
    required this.hero,
    required this.heroBorder,
    required this.heroSurface,
    required this.accentWash,
  });

  final List<Color> background;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color containerLowest;
  final Color containerLow;
  final Color container;
  final Color containerHigh;
  final Color containerHighest;

  /// Surfaces a tonal button may sit on.
  List<Color> get tonalSurfaces => [surface, containerLowest, containerLow, container, containerHigh, containerHighest];
  final Color card;
  final Color cardBorder;
  final Color divider;
  final Color inputFill;
  final Color snackBar;
  final List<Color> hero;
  final Color heroBorder;
  final Color heroSurface;

  /// Opacity of the accent over [containerHigh] for selected chips / segments (keeps >= 7:1 text).
  final double accentWash;

  static _Spec of(_Kind kind) => switch (kind) {
        _Kind.light => _light,
        _Kind.dark => _dark,
        _Kind.vincere => _vincere,
      };

  static const _light = _Spec(
    background: [Color(0xFFF8F9FB), Color(0xFFF3F5F8), Color(0xFFEEF1F5)],
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF15191E),
    onSurfaceVariant: Color(0xFF3F4753),
    outline: Color(0xFF7A8491),
    outlineVariant: Color(0xFFCDD3DA),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFF5F6F8),
    container: Color(0xFFEEF0F3),
    containerHigh: Color(0xFFE7EAEE),
    containerHighest: Color(0xFFE0E4E9),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFDDE1E6),
    divider: Color(0xFFE1E4E8),
    inputFill: Color(0xFFF1F3F6),
    snackBar: Color(0xFF1F2428),
    hero: [Color(0xFF22384F), Color(0xFF142233)],
    heroBorder: Color(0xFF3B5470),
    heroSurface: Color(0xFF0F1B29),
    accentWash: 0.16,
  );

  static const _dark = _Spec(
    background: [Color(0xFF0B0C0E), Color(0xFF0F1114), Color(0xFF131519)],
    surface: Color(0xFF121316),
    onSurface: Color(0xFFECEEF1),
    onSurfaceVariant: Color(0xFFB3B9C2),
    outline: Color(0xFF8A919B),
    outlineVariant: Color(0xFF3A3F47),
    containerLowest: Color(0xFF0B0C0E),
    containerLow: Color(0xFF17191D),
    container: Color(0xFF1C1F24),
    containerHigh: Color(0xFF23262C),
    containerHighest: Color(0xFF2B2F36),
    card: Color(0xFF1A1C20),
    cardBorder: Color(0xFF2C3036),
    divider: Color(0xFF2A2D33),
    inputFill: Color(0xFF1C1F24),
    snackBar: Color(0xFF2B2F36),
    hero: [Color(0xFF262A31), Color(0xFF181A1E)],
    heroBorder: Color(0xFF3F454E),
    heroSurface: Color(0xFF0E0F12),
    accentWash: 0.22,
  );

  static const _vincere = _Spec(
    background: [Color(0xFF061426), Color(0xFF0A2342), Color(0xFF12365C)],
    surface: Color(0xFF0B1524),
    onSurface: Color(0xFFEAF2FA),
    onSurfaceVariant: Color(0xFFB7C7D8),
    outline: Color(0xFF7F95AB),
    outlineVariant: Color(0xFF28527A),
    containerLowest: Color(0xFF07111E),
    containerLow: Color(0xFF10253D),
    container: Color(0xFF12365C),
    containerHigh: Color(0xFF17436A),
    containerHighest: Color(0xFF1B4D78),
    card: Color(0xFF12365C),
    cardBorder: Color(0xFF28527A),
    divider: Color(0xFF26354A),
    inputFill: Color(0xFF12365C),
    snackBar: Color(0xFF17263A),
    hero: [Color(0xFF12385D), Color(0xFF0A2039)],
    heroBorder: Color(0xFF3B739B),
    heroSurface: Color(0xFF061426),
    accentWash: 0.20,
  );
}
