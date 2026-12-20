import 'package:material_ui/material_ui.dart';

/// Cobalt Ink palette from the TYRIOS Field Sales Lite design system.
@immutable
class TyriosColors extends ThemeExtension<TyriosColors> {
  const TyriosColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  static const light = TyriosColors(
    success: Color(0xFF006A61),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFF86F2E4),
    onSuccessContainer: Color(0xFF00201D),
    warning: Color(0xFF872D00),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFDBCE),
    onWarningContainer: Color(0xFF380D00),
  );

  @override
  TyriosColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
  }) {
    return TyriosColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    );
  }

  @override
  TyriosColors lerp(ThemeExtension<TyriosColors>? other, double t) {
    if (other is! TyriosColors) return this;
    return TyriosColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
    );
  }
}

/// Monospace style reserved for phone numbers and counts.
@immutable
class TyriosType extends ThemeExtension<TyriosType> {
  const TyriosType({required this.mono});

  final TextStyle mono;

  @override
  TyriosType copyWith({TextStyle? mono}) => TyriosType(mono: mono ?? this.mono);

  @override
  TyriosType lerp(ThemeExtension<TyriosType>? other, double t) {
    if (other is! TyriosType) return this;
    return TyriosType(mono: TextStyle.lerp(mono, other.mono, t)!);
  }
}

extension TyriosThemeContext on BuildContext {
  TyriosColors get tyriosColors => Theme.of(this).extension<TyriosColors>()!;

  TextStyle get tyriosMono => Theme.of(this).extension<TyriosType>()!.mono;
}

abstract final class TyriosTheme {
  static ThemeData light() {
    const onSurface = Color(0xFF1A1B22);
    const onSurfaceVariant = Color(0xFF444653);
    const outline = Color(0xFF757684);
    const outlineVariant = Color(0xFFC4C5D5);
    const surface = Color(0xFFFBF8FF);
    const primary = Color(0xFF00288E);

    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFF1E40AF),
      onPrimaryContainer: Color(0xFFFFFFFF),
      secondary: Color(0xFF006A61),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFF86F2E4),
      onSecondaryContainer: Color(0xFF00201D),
      tertiary: Color(0xFF611E00),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFFFDBCE),
      onTertiaryContainer: Color(0xFF380D00),
      error: Color(0xFFBA1A1A),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFFDAD6),
      onErrorContainer: Color(0xFF410002),
      surface: surface,
      onSurface: onSurface,
      surfaceDim: Color(0xFFDAD9E3),
      surfaceBright: surface,
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFF4F2FC),
      surfaceContainer: Color(0xFFEEEDF7),
      surfaceContainerHigh: Color(0xFFE8E7F1),
      surfaceContainerHighest: Color(0xFFE3E1EB),
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: onSurface,
      scrim: onSurface,
      inverseSurface: Color(0xFF2F3037),
      onInverseSurface: Color(0xFFF1F0FA),
      inversePrimary: Color(0xFFB8C4FF),
      surfaceTint: primary,
    );

    final textTheme = TextTheme(
      displayLarge: _manrope(36, FontWeight.w700, 44, -0.5),
      headlineLarge: _manrope(24, FontWeight.w700, 30, -0.3),
      headlineMedium: _manrope(20, FontWeight.w600, 26, -0.2),
      headlineSmall: _manrope(18, FontWeight.w600, 24, -0.1),
      titleMedium: _instrument(16, FontWeight.w600, 22, 0),
      titleSmall: _instrument(14, FontWeight.w600, 20, 0),
      bodyLarge: _instrument(16, FontWeight.w400, 24, 0),
      bodyMedium: _instrument(14, FontWeight.w400, 20, 0),
      bodySmall: _instrument(12, FontWeight.w400, 16, 0.1),
      labelLarge: _instrument(14, FontWeight.w600, 20, 0.1),
      labelMedium: _instrument(12, FontWeight.w600, 16, 0.2),
      labelSmall: _instrument(12, FontWeight.w600, 14, 0.3),
    ).apply(bodyColor: onSurface, displayColor: onSurface);

    final mono = TextStyle(
      fontFamily: 'Spline Sans Mono',
      package: 'core_ui',
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 18 / 13,
      color: onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final radius = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );
    final outlineBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: outlineVariant),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
      textTheme: textTheme,
      extensions: [TyriosColors.light, TyriosType(mono: mono)],
      dividerColor: outlineVariant,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.headlineMedium,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: onSurfaceVariant),
        border: outlineBorder,
        enabledBorder: outlineBorder,
        focusedBorder: outlineBorder.copyWith(
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: outlineBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: outlineBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: primary.withValues(alpha: 0.45),
          disabledForegroundColor: scheme.onPrimary.withValues(alpha: 0.8),
          textStyle: textTheme.labelLarge,
          shape: radius,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: onSurface,
          textStyle: textTheme.labelLarge,
          side: const BorderSide(color: outlineVariant),
          shape: radius,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
        extendedTextStyle: textTheme.labelMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: radius,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
    );
  }
}

TextStyle _manrope(
  double size,
  FontWeight weight,
  double lineHeight,
  double letterSpacing,
) {
  return TextStyle(
    fontFamily: 'Manrope',
    package: 'core_ui',
    fontSize: size,
    fontWeight: weight,
    height: lineHeight / size,
    letterSpacing: letterSpacing,
  );
}

TextStyle _instrument(
  double size,
  FontWeight weight,
  double lineHeight,
  double letterSpacing,
) {
  return TextStyle(
    fontFamily: 'Instrument Sans',
    package: 'core_ui',
    fontSize: size,
    fontWeight: weight,
    height: lineHeight / size,
    letterSpacing: letterSpacing,
  );
}
