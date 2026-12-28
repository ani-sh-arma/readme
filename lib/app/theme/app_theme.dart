import 'package:flutter/material.dart';

/// Editorial Material 3 theme factory for ReadMe (Paper Light, Slate Dark, OLED).
class AppTheme {
  AppTheme._();

  static const Color defaultLightAccent = Color(0xFF2B6CB0);
  static const Color defaultDarkAccent = Color(0xFF68A8E8);

  /// Warm editorial Paper Light theme.
  static ThemeData light({Color? accent}) {
    final primary = accent ?? defaultLightAccent;
    final onPrimary = _contrastForeground(primary);
    const scaffold = Color(0xFFF7F4EE);
    const card = Color(0xFFFFFFFF);
    const surfaceContainerLow = Color(0xFFF3EFE8);
    const surfaceContainer = Color(0xFFEDE8DF);
    const surfaceContainerHigh = Color(0xFFE5DFD4);
    const surfaceContainerHighest = Color(0xFFDDD5C8);
    const ink = Color(0xFF1D1B18);
    const mutedInk = Color(0xFF5F584E);
    const outline = Color(0xFFD6CEC0);
    const outlineVariant = Color(0xFFE5DDD0);

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.alphaBlend(primary.withValues(alpha: 0.14), card),
      onPrimaryContainer: primary,
      surface: scaffold,
      onSurface: ink,
      onSurfaceVariant: mutedInk,
      surfaceContainerLowest: card,
      surfaceContainerLow: surfaceContainerLow,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      surfaceContainerHighest: surfaceContainerHighest,
      outline: outline,
      outlineVariant: outlineVariant,
    );

    return _buildTheme(
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardColor: card,
      isOled: false,
    );
  }

  /// Refined Slate Dark theme designed for extended evening reading.
  static ThemeData dark({Color? accent}) {
    final primary = accent ?? defaultDarkAccent;
    final onPrimary = _contrastForeground(primary);
    const scaffold = Color(0xFF111318);
    const surface = Color(0xFF191C24);
    const surfaceLow = Color(0xFF151820);
    const surfaceHigh = Color(0xFF212530);
    const surfaceHighest = Color(0xFF2A2F3D);
    const ink = Color(0xFFE6E9EF);
    const mutedInk = Color(0xFF9BA2B0);
    const outline = Color(0xFF343A4A);
    const outlineVariant = Color(0xFF252A36);

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.alphaBlend(
        primary.withValues(alpha: 0.2),
        surface,
      ),
      onPrimaryContainer: primary,
      surface: scaffold,
      onSurface: ink,
      onSurfaceVariant: mutedInk,
      surfaceContainerLowest: const Color(0xFF0C0E12),
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      outline: outline,
      outlineVariant: outlineVariant,
    );

    return _buildTheme(
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardColor: surface,
      isOled: false,
    );
  }

  /// True black OLED theme with zero ink ripples for crisp night readability.
  static ThemeData oled({Color? accent}) {
    final primary = accent ?? defaultDarkAccent;
    final onPrimary = _contrastForeground(primary);
    const scaffold = Color(0xFF000000);
    const surface = Color(0xFF0D0F14);
    const surfaceLow = Color(0xFF07080B);
    const surfaceHigh = Color(0xFF151821);
    const surfaceHighest = Color(0xFF1E222E);
    const ink = Color(0xFFE3E2DD);
    const mutedInk = Color(0xFF9296A0);
    const outline = Color(0xFF282D38);
    const outlineVariant = Color(0xFF1A1E26);

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.alphaBlend(
        primary.withValues(alpha: 0.22),
        surface,
      ),
      onPrimaryContainer: primary,
      surface: scaffold,
      onSurface: ink,
      onSurfaceVariant: mutedInk,
      surfaceContainerLowest: scaffold,
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      outline: outline,
      outlineVariant: outlineVariant,
    );

    return _buildTheme(
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardColor: surface,
      isOled: true,
    );
  }

  static Color _contrastForeground(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF111318);
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required Color cardColor,
    required bool isOled,
  }) {
    final baseText = colorScheme.brightness == Brightness.dark
        ? Typography.material2021().white
        : Typography.material2021().black;

    final textTheme = baseText
        .copyWith(
          displayLarge: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            height: 1.15,
          ),
          displayMedium: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.2,
          ),
          headlineLarge: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            height: 1.22,
          ),
          headlineMedium: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            height: 1.25,
          ),
          titleLarge: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            height: 1.3,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            height: 1.35,
          ),
          titleSmall: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
          bodyLarge: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
          bodyMedium: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
          bodySmall: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
          labelLarge: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
            height: 1.25,
          ),
          labelMedium: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
            height: 1.2,
          ),
          labelSmall: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.35,
            height: 1.2,
          ),
        )
        .apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        );

    final isLight = colorScheme.brightness == Brightness.light;
    final navBg = isOled ? Colors.black : colorScheme.surfaceContainerLow;
    final indicatorColor = colorScheme.primaryContainer;

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      canvasColor: scaffoldBackgroundColor,
      splashFactory: isOled ? NoSplash.splashFactory : InkSparkle.splashFactory,
      highlightColor: isOled
          ? Colors.transparent
          : colorScheme.onSurface.withValues(alpha: 0.05),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant,
            width: isLight ? 1 : 0.8,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        selectedColor: colorScheme.primaryContainer,
        disabledColor: colorScheme.surfaceContainerLow,
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        checkmarkColor: colorScheme.onPrimaryContainer,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: indicatorColor,
        indicatorShape: const StadiumBorder(),
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
            size: 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall!.copyWith(
            color: selected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: navBg,
        indicatorColor: indicatorColor,
        indicatorShape: const StadiumBorder(),
        useIndicator: true,
        selectedIconTheme: IconThemeData(
          color: colorScheme.onPrimaryContainer,
          size: 23,
        ),
        unselectedIconTheme: IconThemeData(
          color: colorScheme.onSurfaceVariant,
          size: 23,
        ),
        selectedLabelTextStyle: textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: colorScheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.error),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isLight
            ? const Color(0xFF1D1B18)
            : colorScheme.surfaceContainerHighest,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isLight ? const Color(0xFFFAF8F5) : colorScheme.onSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
