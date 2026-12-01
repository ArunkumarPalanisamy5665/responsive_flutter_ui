import 'package:flutter/material.dart';
import '../typography/typography_tokens.dart';
import 'design_tokens.dart';

/// Design aesthetic presets.
///
/// Each preset is a complete, original design language: a seed colour, a
/// spacing rhythm, a shape scale and a surface treatment. None of them is
/// tied to a particular industry — a preset describes *how the UI carries
/// itself*, not what the app is for.
enum MagicPreset {
  /// Vivid blue seed, generous radii, soft elevation. A contemporary product look.
  modern,

  /// Warm gold seed on near-black/ivory surfaces, tighter radii, more elevation.
  premium,

  /// Near-monochrome, flat, maximum whitespace.
  minimal,

  /// Deep navy seed, compact density, small radii. Built for data-dense tools.
  enterprise,

  /// Restrained neutral surfaces, hairline borders, almost no shadow.
  ///
  /// The flagship premium look: a soft off-white page, cards a shade lighter
  /// than the page and separated by a single-pixel outline rather than a drop
  /// shadow, with a calm desaturated accent. Suits dashboards, consoles and
  /// content tools in any industry.
  premiumSaaS,

  /// Editorial and severe: near-square corners, wide whitespace, no shadow.
  ///
  /// Draws hierarchy from type and space alone. Suits fashion, publishing and
  /// portfolio work where imagery should carry the page.
  luxuryMinimal,

  /// Confident deep accent, rounded geometry, one soft ambient shadow.
  ///
  /// Reads as trustworthy and modern without the flatness of [premiumSaaS].
  /// Suits finance, commerce and consumer products.
  modernFintech,
}

/// Generates cohesive Material 3 [ThemeData] for a [MagicPreset].
///
/// The generated [TextTheme] is sized for a compact (phone) viewport. When the
/// app is wrapped with `MagicAdaptive.builder()` and
/// `MagicTypographyPolicy.fluid` is active, those sizes are interpolated up for
/// larger viewports at build time, so one theme covers every screen size.
///
/// ## Branding
///
/// A preset is a starting point, not a cage. Override the accent, the shape
/// scale or both without rebuilding the component theming:
///
/// ```dart
/// MagicThemeFactory.createTheme(
///   preset: MagicPreset.premiumSaaS,
///   brightness: Brightness.light,
///   seedColor: const Color(0xFF2F6F4E),            // your brand accent
///   tokens: (t) => t.copyWith(radiusLarge: 20),    // your shape language
/// );
/// ```
class MagicThemeFactory {
  MagicThemeFactory._();

  /// Creates a light or dark theme for the chosen [preset].
  ///
  /// [seedColor] replaces the preset's accent while keeping its surface
  /// treatment, spacing and shape. [tokens] receives the preset's tokens and
  /// returns the set to use, so a brand can adjust one value in isolation.
  ///
  /// There is deliberately no `viewportWidth` parameter. Baking a wide-viewport
  /// type scale in here while the engine is also adapting typography applied
  /// the growth twice and produced text roughly 30% oversized. If you need a
  /// static pre-sized theme — for a golden test, or an app that does not
  /// install the engine — build it explicitly and turn the runtime pass off:
  ///
  /// ```dart
  /// final textTheme = MagicTypographyTokens.fromViewport(viewportWidth: 1440)
  ///     .toTextTheme();
  /// // ...and use MagicTypographyPolicy.systemOnly so it is not scaled again.
  /// ```
  static ThemeData createTheme({
    required MagicPreset preset,
    required Brightness brightness,
    String? fontFamily = MagicTypographyTokens.defaultFontFamily,
    String? headingFontFamily,
    Color? seedColor,
    Color? secondarySeed,
    Color? tertiarySeed,
    double surfaceBlend = 0.0,
    MagicDesignTokens Function(MagicDesignTokens tokens)? tokens,
  }) {
    final isDark = brightness == Brightness.dark;
    final spec = _specFor(preset, isDark, seedColor);
    var scheme = spec.colorScheme;
    if (secondarySeed != null || tertiarySeed != null) {
      final sec = secondarySeed != null
          ? ColorScheme.fromSeed(
              seedColor: secondarySeed, brightness: brightness)
          : null;
      final ter = tertiarySeed != null
          ? ColorScheme.fromSeed(
              seedColor: tertiarySeed, brightness: brightness)
          : null;
      scheme = scheme.copyWith(
        secondary: sec?.primary,
        onSecondary: sec?.onPrimary,
        secondaryContainer: sec?.primaryContainer,
        onSecondaryContainer: sec?.onPrimaryContainer,
        tertiary: ter?.primary,
        onTertiary: ter?.onPrimary,
        tertiaryContainer: ter?.primaryContainer,
        onTertiaryContainer: ter?.onPrimaryContainer,
      );
    }
    if (surfaceBlend > 0.0) {
      final alpha = surfaceBlend.clamp(0.0, 0.25);
      scheme = scheme.copyWith(
        surface: Color.lerp(scheme.surface, scheme.primary, alpha),
        surfaceContainerLowest: Color.lerp(
          scheme.surfaceContainerLowest,
          scheme.primary,
          alpha * 0.45,
        ),
      );
    }
    final resolvedTokens = tokens?.call(spec.tokens) ?? spec.tokens;

    var textTheme = MagicTypographyTokens.fromViewport(
      viewportWidth: 360.0,
      fontFamily: fontFamily,
    ).toTextTheme();

    if (headingFontFamily != null) {
      textTheme = textTheme.copyWith(
        displayLarge:
            textTheme.displayLarge?.copyWith(fontFamily: headingFontFamily),
        displayMedium:
            textTheme.displayMedium?.copyWith(fontFamily: headingFontFamily),
        displaySmall:
            textTheme.displaySmall?.copyWith(fontFamily: headingFontFamily),
        headlineLarge:
            textTheme.headlineLarge?.copyWith(fontFamily: headingFontFamily),
        headlineMedium:
            textTheme.headlineMedium?.copyWith(fontFamily: headingFontFamily),
        headlineSmall:
            textTheme.headlineSmall?.copyWith(fontFamily: headingFontFamily),
        titleLarge:
            textTheme.titleLarge?.copyWith(fontFamily: headingFontFamily),
      );
    }

    return _assemble(
      colorScheme: scheme,
      tokens: resolvedTokens,
      textTheme: textTheme,
      fontFamily: fontFamily,
      visualDensity: spec.visualDensity,
    );
  }

  static _PresetSpec _specFor(MagicPreset preset, bool isDark, Color? seed) {
    switch (preset) {
      case MagicPreset.modern:
        final modernSeed = seed ?? const Color(0xFF2563EB);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: modernSeed,
            isDark: isDark,
            surface: isDark ? const Color(0xFF090B0F) : const Color(0xFFF8FAFC),
            card: isDark ? const Color(0xFF11141B) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF1A1F29) : const Color(0xFFF1F5F9),
            border: isDark ? const Color(0xFF262B36) : const Color(0xFFE2E8F0),
            onSurface:
                isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
            onSurfaceVariant:
                isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
            primary: seed ??
                (isDark ? const Color(0xFF2563EB) : const Color(0xFF2563EB)),
            onPrimary: Colors.white,
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 6.0,
            radiusMedium: 10.0,
            radiusLarge: 14.0,
            spaceSmall: 6.0,
            spaceMedium: 14.0,
            spaceLarge: 20.0,
            spaceXLarge: 28.0,
            cardElevation: 1.0,
            outlined: false,
            shadowOpacity: 0.04,
            controlHeight: 38.0,
          ),
        );

      case MagicPreset.premium:
        final premSeed = seed ?? const Color(0xFFB8860B);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: premSeed,
            isDark: isDark,
            surface: isDark ? const Color(0xFF100E0A) : const Color(0xFFFAF9F6),
            card: isDark ? const Color(0xFF181510) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF231F18) : const Color(0xFFF3EFE6),
            border: isDark ? const Color(0xFF2E2920) : const Color(0xFFE7E0D3),
            onSurface:
                isDark ? const Color(0xFFFAF8F5) : const Color(0xFF1C1917),
            onSurfaceVariant:
                isDark ? const Color(0xFFA8A29E) : const Color(0xFF57534E),
            primary: seed ??
                (isDark ? const Color(0xFFEAB308) : const Color(0xFFA16207)),
            onPrimary: isDark ? const Color(0xFF1C1917) : Colors.white,
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 6.0,
            radiusMedium: 10.0,
            radiusLarge: 16.0,
            spaceSmall: 10.0,
            spaceMedium: 20.0,
            spaceLarge: 30.0,
            spaceXLarge: 40.0,
            cardElevation: 2.0,
            outlined: false,
            shadowOpacity: 0.06,
          ),
        );

      case MagicPreset.minimal:
        final minSeed = seed ?? const Color(0xFF18181B);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: minSeed,
            isDark: isDark,
            variant: DynamicSchemeVariant.monochrome,
            surface: isDark ? const Color(0xFF09090B) : const Color(0xFFFAFAFA),
            card: isDark ? const Color(0xFF111113) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF18181B) : const Color(0xFFF4F4F5),
            border: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
            onSurface:
                isDark ? const Color(0xFFFAFAFA) : const Color(0xFF09090B),
            onSurfaceVariant:
                isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B),
            primary: seed ??
                (isDark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B)),
            onPrimary:
                isDark ? const Color(0xFF09090B) : const Color(0xFFFAFAFA),
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 4.0,
            radiusMedium: 8.0,
            radiusLarge: 12.0,
            spaceSmall: 12.0,
            spaceMedium: 24.0,
            spaceLarge: 36.0,
            spaceXLarge: 48.0,
            cardElevation: 0.0,
          ),
        );

      case MagicPreset.enterprise:
        final entSeed = seed ?? const Color(0xFF1E3A8A);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: entSeed,
            isDark: isDark,
            surface: isDark ? const Color(0xFF0B0F17) : const Color(0xFFF4F6F9),
            card: isDark ? const Color(0xFF111827) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            border: isDark ? const Color(0xFF283548) : const Color(0xFFCBD5E1),
            onSurface:
                isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
            onSurfaceVariant:
                isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
            primary: seed ??
                (isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E40AF)),
            onPrimary: isDark ? const Color(0xFF0F172A) : Colors.white,
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 4.0,
            radiusMedium: 6.0,
            radiusLarge: 10.0,
            spaceSmall: 6.0,
            spaceMedium: 12.0,
            spaceLarge: 18.0,
            spaceXLarge: 24.0,
            cardElevation: 0.0,
            outlined: true,
            shadowOpacity: 0.04,
            controlHeight: 38.0,
          ),
          visualDensity: VisualDensity.compact,
        );

      case MagicPreset.premiumSaaS:
        final saasSeed = seed ?? const Color(0xFF2563EB);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: saasSeed,
            isDark: isDark,
            surface: isDark ? const Color(0xFF09090B) : const Color(0xFFF8FAFC),
            card: isDark ? const Color(0xFF111114) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF1C1C21) : const Color(0xFFF1F5F9),
            border: isDark ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
            onSurface:
                isDark ? const Color(0xFFFAFAFA) : const Color(0xFF09090B),
            onSurfaceVariant:
                isDark ? const Color(0xFFA1A1AA) : const Color(0xFF475569),
            primary: seed ??
                (isDark ? const Color(0xFF2563EB) : const Color(0xFF2563EB)),
            onPrimary: Colors.white,
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 6.0,
            radiusMedium: 8.0,
            radiusLarge: 12.0,
            spaceSmall: 6.0,
            spaceMedium: 14.0,
            spaceLarge: 20.0,
            spaceXLarge: 32.0,
            cardElevation: 0.0,
            outlined: true,
            shadowOpacity: 0.03,
            controlHeight: 38.0,
            contentMaxWidth: 1280.0,
          ),
        );

      case MagicPreset.luxuryMinimal:
        final luxSeed = seed ?? const Color(0xFF18181B);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: luxSeed,
            isDark: isDark,
            variant: DynamicSchemeVariant.neutral,
            surface: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFFBFAF8),
            card: isDark ? const Color(0xFF141414) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF1F1F1F) : const Color(0xFFF3F1ED),
            border: isDark ? const Color(0xFF292929) : const Color(0xFFE5E2DC),
            onSurface:
                isDark ? const Color(0xFFFAFAFA) : const Color(0xFF111111),
            onSurfaceVariant:
                isDark ? const Color(0xFFA3A3A3) : const Color(0xFF525252),
            primary: seed ??
                (isDark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B)),
            onPrimary:
                isDark ? const Color(0xFF0A0A0A) : const Color(0xFFFAFAFA),
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 2.0,
            radiusMedium: 4.0,
            radiusLarge: 6.0,
            spaceSmall: 12.0,
            spaceMedium: 28.0,
            spaceLarge: 44.0,
            spaceXLarge: 64.0,
            cardElevation: 0.0,
            contentMaxWidth: 1100.0,
            controlHeight: 48.0,
          ),
        );

      case MagicPreset.modernFintech:
        final fintechSeed = seed ?? const Color(0xFF0F766E);
        return _PresetSpec(
          colorScheme: _tunedScheme(
            seed: fintechSeed,
            isDark: isDark,
            surface: isDark ? const Color(0xFF090D0D) : const Color(0xFFF6F9F8),
            card: isDark ? const Color(0xFF111717) : const Color(0xFFFFFFFF),
            surfaceHigh:
                isDark ? const Color(0xFF1A2323) : const Color(0xFFEBF2F0),
            border: isDark ? const Color(0xFF243030) : const Color(0xFFDCE5E2),
            onSurface:
                isDark ? const Color(0xFFF4F7F6) : const Color(0xFF0B1514),
            onSurfaceVariant:
                isDark ? const Color(0xFF94A6A3) : const Color(0xFF526663),
            primary: seed ??
                (isDark ? const Color(0xFF14B8A6) : const Color(0xFF0F766E)),
            onPrimary: isDark ? const Color(0xFF042F2E) : Colors.white,
          ),
          tokens: const MagicDesignTokens(
            radiusSmall: 6.0,
            radiusMedium: 8.0,
            radiusLarge: 14.0,
            spaceSmall: 6.0,
            spaceMedium: 14.0,
            spaceLarge: 22.0,
            spaceXLarge: 32.0,
            cardElevation: 1.0,
            outlined: false,
            shadowOpacity: 0.05,
            shadowBlur: 12.0,
            shadowOffsetY: 2.0,
            contentMaxWidth: 1240.0,
            controlHeight: 40.0,
          ),
        );
    }
  }

  static ColorScheme _tunedScheme({
    required Color seed,
    required bool isDark,
    required Color surface,
    required Color card,
    required Color surfaceHigh,
    required Color border,
    required Color onSurface,
    required Color onSurfaceVariant,
    Color? primary,
    Color? onPrimary,
    DynamicSchemeVariant variant = DynamicSchemeVariant.tonalSpot,
  }) {
    final base = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: isDark ? Brightness.dark : Brightness.light,
      dynamicSchemeVariant: variant,
      primary: primary,
      onPrimary: onPrimary,
    );
    return base.copyWith(
      surface: surface,
      surfaceContainerLowest: card,
      surfaceContainerLow: Color.lerp(surface, card, 0.5) ?? card,
      surfaceContainer: surfaceHigh,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHigh,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: Color.lerp(border, onSurfaceVariant, 0.35) ?? border,
      outlineVariant: border,
      secondaryContainer: isDark
          ? Color.lerp(card, base.primary, 0.20)
          : Color.lerp(card, base.primary, 0.11),
      onSecondaryContainer: onSurface,
    );
  }

  /// Builds the shared component theming every preset uses, so a preset only
  /// has to describe its colours, tokens and density.
  static ThemeData _assemble({
    required ColorScheme colorScheme,
    required MagicDesignTokens tokens,
    required TextTheme textTheme,
    required String? fontFamily,
    VisualDensity? visualDensity,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final mediumRadius = BorderRadius.circular(tokens.radiusMedium);
    final largeRadius = BorderRadius.circular(tokens.radiusLarge);
    final smallRadius = BorderRadius.circular(tokens.radiusSmall);

    // Cards sit on their own surface role so they separate from the page.
    // When a preset is outlined, the separation is carried by a hairline and
    // the elevation is dropped to zero: a border *and* a shadow is the
    // combination that reads as cluttered.
    final cardColor = colorScheme.surfaceContainerLowest;
    final hairline = BorderSide(
      color: colorScheme.outlineVariant,
      width: tokens.borderWidth,
    );
    final cardElevation = tokens.outlined ? 0.0 : tokens.cardElevation;

    OutlineInputBorder inputBorder(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: mediumRadius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final buttonShape = RoundedRectangleBorder(borderRadius: mediumRadius);
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: tokens.spaceLarge,
      vertical: tokens.spaceSmall + 4,
    );
    final controlSize = Size(0, tokens.controlHeight);

    final coloredTextTheme = textTheme.apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      textTheme: coloredTextTheme,
      visualDensity: visualDensity,
      scaffoldBackgroundColor: colorScheme.surface,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colorScheme.primary,
        selectionColor: colorScheme.primary.withValues(alpha: 0.22),
        selectionHandleColor: colorScheme.primary,
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: tokens.outlined ? 0.0 : tokens.cardElevation,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: cardElevation,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shadowColor: colorScheme.shadow.withValues(
          alpha: tokens.shadowOpacity * 4,
        ),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: largeRadius,
          side: tokens.outlined ? hairline : BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll<OutlinedBorder>(buttonShape),
          padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(buttonPadding),
          minimumSize: WidgetStatePropertyAll<Size>(controlSize),
          elevation: const WidgetStatePropertyAll<double>(0),
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return colorScheme.onSurface.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.pressed)) {
              return Color.lerp(colorScheme.primary, colorScheme.scrim, 0.14) ??
                  colorScheme.primary;
            }
            if (states.contains(WidgetState.hovered)) {
              return Color.lerp(
                      colorScheme.primary, colorScheme.surface, 0.08) ??
                  colorScheme.primary;
            }
            return colorScheme.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return colorScheme.onSurface.withValues(alpha: 0.38);
            }
            return colorScheme.onPrimary;
          }),
          overlayColor: WidgetStatePropertyAll<Color>(
            colorScheme.onPrimary.withValues(alpha: 0.08),
          ),
          textStyle: WidgetStatePropertyAll<TextStyle?>(
            textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: buttonShape,
          padding: buttonPadding,
          minimumSize: controlSize,
          elevation: cardElevation,
          backgroundColor: cardColor,
          foregroundColor: colorScheme.onSurface,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll<OutlinedBorder>(buttonShape),
          padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(buttonPadding),
          minimumSize: WidgetStatePropertyAll<Size>(controlSize),
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return colorScheme.surfaceContainerHigh;
            }
            if (states.contains(WidgetState.hovered)) {
              return colorScheme.surfaceContainerLow;
            }
            return Colors.transparent;
          }),
          side: WidgetStateProperty.resolveWith<BorderSide>((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                width: tokens.borderWidth,
              );
            }
            if (states.contains(WidgetState.focused)) {
              return BorderSide(
                color: colorScheme.primary,
                width: tokens.borderWidth + 0.5,
              );
            }
            if (states.contains(WidgetState.hovered)) {
              return BorderSide(
                color: colorScheme.outline,
                width: tokens.borderWidth,
              );
            }
            return hairline;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return colorScheme.onSurface.withValues(alpha: 0.38);
            }
            return colorScheme.onSurface;
          }),
          textStyle: WidgetStatePropertyAll<TextStyle?>(
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: buttonShape,
          minimumSize: controlSize,
          foregroundColor: colorScheme.primary,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: tokens.outlined
            ? cardColor
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.42),
        hoverColor: colorScheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: inputBorder(colorScheme.outlineVariant, tokens.borderWidth),
        enabledBorder:
            inputBorder(colorScheme.outlineVariant, tokens.borderWidth),
        focusedBorder:
            inputBorder(colorScheme.primary, tokens.borderWidth + 0.5),
        errorBorder: inputBorder(colorScheme.error, tokens.borderWidth),
        focusedErrorBorder:
            inputBorder(colorScheme.error, tokens.borderWidth + 0.5),
        disabledBorder: inputBorder(
          colorScheme.outlineVariant.withValues(alpha: 0.5),
          tokens.borderWidth,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll<Color>(
          isDark ? colorScheme.onSurface : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return colorScheme.outlineVariant.withValues(alpha: 0.8);
        }),
        trackOutlineWidth: const WidgetStatePropertyAll<double>(1.0),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular((tokens.radiusSmall * 0.6).clamp(3, 6)),
        ),
        side: BorderSide(
          color: colorScheme.outline,
          width: tokens.borderWidth + 0.25,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.outline;
        }),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6.0,
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        thumbColor: Colors.white,
        overlayColor: colorScheme.primary.withValues(alpha: 0.14),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 9.0,
          elevation: 3.0,
          pressedElevation: 5.0,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: colorScheme.outlineVariant,
        indicatorColor: colorScheme.primary,
        labelColor: colorScheme.onSurface,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.radiusLarge + 4),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: mediumRadius,
          side: hairline,
        ),
        textStyle: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: smallRadius),
        side: tokens.outlined ? hairline : BorderSide.none,
        backgroundColor: cardColor,
        padding: EdgeInsets.symmetric(
          horizontal: tokens.spaceSmall,
          vertical: tokens.spaceSmall * 0.5,
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: tokens.outlined ? 1.0 : tokens.cardElevation * 3,
        shape: RoundedRectangleBorder(
          borderRadius: largeRadius,
          side: tokens.outlined ? hairline : BorderSide.none,
        ),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          color: colorScheme.onSurface,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 60,
        elevation: 0.0,
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colorScheme.primary, size: 22);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelSmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            );
          }
          return textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: cardColor,
        indicatorColor: Color.lerp(
          cardColor,
          colorScheme.primary,
          isDark ? 0.22 : 0.12,
        ),
        indicatorShape: RoundedRectangleBorder(borderRadius: mediumRadius),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
      ),
      // Colours are set explicitly. A TextStyle supplied to a component theme
      // is used as given, so a style with a null colour does not pick up the
      // scheme's onSurface and can render near-invisible against the surface.
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: largeRadius),
        textColor: colorScheme.onSurface,
        iconColor: colorScheme.onSurfaceVariant,
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: tokens.borderWidth,
        space: tokens.borderWidth,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: mediumRadius),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface,
          borderRadius: smallRadius,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
      ),
    );
  }
}

@immutable
class _PresetSpec {
  const _PresetSpec({
    required this.colorScheme,
    required this.tokens,
    this.visualDensity,
  });

  final ColorScheme colorScheme;
  final MagicDesignTokens tokens;
  final VisualDensity? visualDensity;
}
