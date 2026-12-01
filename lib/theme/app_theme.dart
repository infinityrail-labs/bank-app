/// The app's Material theme, built from the Tailwind tokens. Components follow Material UI conventions:
/// flat app bar with a hairline border, outlined cards with a soft shadow, contained primary buttons,
/// outlined floating-label text fields with a thick focus ring, rounded dialogs, floating snackbars.
library;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Colours with a meaning (success, warning, danger, info) and their soft "tonal" backgrounds, which a plain
/// Material ColorScheme does not have. Read them with `context.semantic`.
@immutable
class SemanticColors extends ThemeExtension<SemanticColors> {
  const SemanticColors({
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.infoSoft,
    required this.mutedSoft,
  });

  final Color success,
      successSoft,
      warning,
      warningSoft,
      danger,
      dangerSoft,
      info,
      infoSoft,
      mutedSoft;

  static const light = SemanticColors(
    success: Tw.emerald700,
    successSoft: Tw.emerald100,
    warning: Tw.amber700,
    warningSoft: Tw.amber100,
    danger: Tw.rose700,
    dangerSoft: Tw.rose100,
    info: Tw.indigo700,
    infoSoft: Tw.indigo100,
    mutedSoft: Tw.slate100,
  );

  static const dark = SemanticColors(
    success: Tw.emerald400,
    successSoft: Color(0xFF0B3B2E),
    warning: Tw.amber400,
    warningSoft: Color(0xFF3B2A0B),
    danger: Tw.rose400,
    dangerSoft: Color(0xFF4C1022),
    info: Tw.indigo300,
    infoSoft: Color(0xFF26256B),
    mutedSoft: Tw.slate800,
  );

  @override
  SemanticColors copyWith(
          {Color? success,
          Color? successSoft,
          Color? warning,
          Color? warningSoft,
          Color? danger,
          Color? dangerSoft,
          Color? info,
          Color? infoSoft,
          Color? mutedSoft}) =>
      SemanticColors(
        success: success ?? this.success,
        successSoft: successSoft ?? this.successSoft,
        warning: warning ?? this.warning,
        warningSoft: warningSoft ?? this.warningSoft,
        danger: danger ?? this.danger,
        dangerSoft: dangerSoft ?? this.dangerSoft,
        info: info ?? this.info,
        infoSoft: infoSoft ?? this.infoSoft,
        mutedSoft: mutedSoft ?? this.mutedSoft,
      );

  @override
  SemanticColors lerp(ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SemanticColors(
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      danger: l(danger, other.danger),
      dangerSoft: l(dangerSoft, other.dangerSoft),
      info: l(info, other.info),
      infoSoft: l(infoSoft, other.infoSoft),
      mutedSoft: l(mutedSoft, other.mutedSoft),
    );
  }
}

extension ThemeShortcuts on BuildContext {
  /// The meaning colours for the current theme. Falls back by brightness, so a widget placed under a plain
  /// MaterialApp (without our theme) still works instead of crashing.
  SemanticColors get semantic {
    final theme = Theme.of(this);
    return theme.extension<SemanticColors>() ??
        (theme.brightness == Brightness.dark
            ? SemanticColors.dark
            : SemanticColors.light);
  }

  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

/// Text sizes follow Tailwind's scale (text-xs 12/16 ... text-3xl 30/36). Digits are tabular, so columns of
/// money line up.
TextTheme _textTheme(Color ink, Color muted) {
  const tabular = [FontFeature.tabularFigures()];
  TextStyle s(double size, double height, FontWeight weight,
          {double spacing = 0, Color? color, List<FontFeature>? features}) =>
      TextStyle(
          fontSize: size,
          height: height / size,
          fontWeight: weight,
          letterSpacing: spacing,
          color: color ?? ink,
          fontFeatures: features);
  return TextTheme(
    displaySmall: s(30, 36, FontWeight.w700, spacing: -0.6, features: tabular),
    headlineMedium: s(24, 32, FontWeight.w600, spacing: -0.3),
    headlineSmall: s(20, 28, FontWeight.w600, spacing: -0.2),
    titleLarge: s(18, 28, FontWeight.w600),
    titleMedium: s(16, 24, FontWeight.w600),
    titleSmall: s(14, 20, FontWeight.w600),
    bodyLarge: s(16, 24, FontWeight.w400),
    bodyMedium: s(14, 20, FontWeight.w400),
    bodySmall: s(12, 16, FontWeight.w400, color: muted),
    labelLarge: s(14, 20, FontWeight.w600),
    labelMedium: s(12, 16, FontWeight.w600, spacing: 0.2),
    labelSmall: s(11, 16, FontWeight.w600, spacing: 0.5, color: muted),
  );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;

  final scheme = dark
      ? const ColorScheme(
          brightness: Brightness.dark,
          primary: Tw.indigo400,
          onPrimary: Tw.slate950,
          primaryContainer: Tw.indigo900,
          onPrimaryContainer: Tw.indigo100,
          secondary: Tw.slate300,
          onSecondary: Tw.slate900,
          secondaryContainer: Tw.slate700,
          onSecondaryContainer: Tw.slate100,
          tertiary: Tw.violet500,
          onTertiary: Colors.white,
          error: Tw.rose400,
          onError: Tw.slate950,
          errorContainer: Color(0xFF4C1022),
          onErrorContainer: Tw.rose100,
          surface: Tw.slate900,
          onSurface: Tw.slate100,
          onSurfaceVariant: Tw.slate400,
          surfaceContainerLowest: Tw.slate950,
          surfaceContainerLow: Tw.slate900,
          surfaceContainer: Tw.slate800,
          surfaceContainerHigh: Color(0xFF273449),
          surfaceContainerHighest: Tw.slate700,
          outline: Tw.slate600,
          outlineVariant: Tw.slate700,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: Tw.slate100,
          onInverseSurface: Tw.slate900,
          inversePrimary: Tw.indigo600,
        )
      : const ColorScheme(
          brightness: Brightness.light,
          primary: Tw.indigo600,
          onPrimary: Colors.white,
          primaryContainer: Tw.indigo100,
          onPrimaryContainer: Tw.indigo900,
          secondary: Tw.slate700,
          onSecondary: Colors.white,
          secondaryContainer: Tw.slate100,
          onSecondaryContainer: Tw.slate900,
          tertiary: Tw.violet600,
          onTertiary: Colors.white,
          error: Tw.rose600,
          onError: Colors.white,
          errorContainer: Tw.rose100,
          onErrorContainer: Tw.rose900,
          surface: Colors.white,
          onSurface: Tw.slate900,
          onSurfaceVariant: Tw.slate600,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Tw.slate50,
          surfaceContainer: Tw.slate100,
          surfaceContainerHigh: Tw.slate200,
          surfaceContainerHighest: Tw.slate300,
          outline: Tw.slate300,
          outlineVariant: Tw.slate200,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: Tw.slate800,
          onInverseSurface: Tw.slate50,
          inversePrimary: Tw.indigo300,
        );

  final text = _textTheme(scheme.onSurface, scheme.onSurfaceVariant);
  final fieldFill = dark ? Tw.slate800 : Colors.white;
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
          borderRadius: BorderRadius.circular(Rad.lg),
          borderSide: BorderSide(color: color, width: width));
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.lg));
  const buttonPadding =
      EdgeInsets.symmetric(horizontal: Sp.x5, vertical: Sp.x3);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: dark ? Tw.slate950 : Tw.slate50,
    canvasColor: scheme.surface,
    dividerColor: scheme.outlineVariant,
    splashFactory:
        InkRipple.splashFactory, // the Material UI "ripple" on every tap
    visualDensity: VisualDensity.standard,
    extensions: [dark ? SemanticColors.dark : SemanticColors.light],
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      backgroundColor: Colors.transparent, // the aurora shows through
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rad.xl),
          side: BorderSide(color: scheme.outlineVariant)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          elevation: 1,
          shadowColor: Colors.black54,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: text.labelLarge,
          minimumSize: const Size(64, 44)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            padding: buttonPadding,
            shape: buttonShape,
            textStyle: text.labelLarge,
            minimumSize: const Size(64, 44))),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: text.labelLarge,
          side: BorderSide(color: scheme.outline),
          minimumSize: const Size(64, 44)),
    ),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            padding:
                const EdgeInsets.symmetric(horizontal: Sp.x3, vertical: Sp.x2),
            shape: buttonShape,
            textStyle: text.labelLarge)),
    iconButtonTheme:
        IconButtonThemeData(style: IconButton.styleFrom(shape: buttonShape)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFill,
      isDense: false,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: Sp.x4, vertical: Sp.x4),
      border: border(scheme.outline),
      enabledBorder: border(scheme.outline),
      focusedBorder: border(scheme.primary, 2),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 2),
      disabledBorder: border(scheme.outlineVariant),
      labelStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      floatingLabelStyle: text.bodyMedium
          ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
      helperStyle: text.bodySmall,
      errorStyle: text.bodySmall?.copyWith(color: scheme.error),
      hintStyle: text.bodyMedium
          ?.copyWith(color: scheme.onSurfaceVariant.withValues(alpha: 0.7)),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      labelStyle: text.labelMedium,
      padding: const EdgeInsets.symmetric(horizontal: Sp.x1),
    ),
    dialogTheme: DialogThemeData(
      elevation: 8,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.x2l)),
      titleTextStyle: text.titleLarge,
      contentTextStyle:
          text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle:
          text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.lg)),
      elevation: 6,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      indicatorShape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.x2l)),
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
    ),
    drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        width: 272),
    listTileTheme: ListTileThemeData(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.lg)),
      iconColor: scheme.onSurfaceVariant,
      selectedColor: scheme.primary,
      selectedTileColor: scheme.primaryContainer,
      titleTextStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      subtitleTextStyle: text.bodySmall,
    ),
    dividerTheme:
        DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: buttonShape,
        side: BorderSide(color: scheme.outline),
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: scheme.onPrimaryContainer,
        textStyle: text.labelLarge,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
          color: Tw.slate800, borderRadius: BorderRadius.circular(Rad.md)),
      textStyle: text.bodySmall?.copyWith(color: Colors.white),
    ),
    popupMenuTheme: PopupMenuThemeData(
      elevation: 6,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rad.xl),
          side: BorderSide(color: scheme.outlineVariant)),
    ),
  );
}
