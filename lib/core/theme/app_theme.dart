import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get light {
    const scaffold = Color(0xFFE8ECD9);
    const surface = Color(0xFFF8F9F2);
    const surfaceHigh = Color(0xFFFDFDF8);
    const primary = Color(0xFF3D5308);
    const secondary = Color(0xFF8F9D72);
    const onSurface = Color(0xFF39451A);
    const outline = Color(0xFFC9D1B8);
    const outlineVariant = Color(0xFFDCE2CF);

    final scheme = const ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Color(0xFF27310D),
      surface: surface,
      onSurface: onSurface,
      error: Color(0xFFB2442E),
      onError: Colors.white,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: Colors.black,
    ).copyWith(
      surfaceContainerHighest: const Color(0xFFEFF3E4),
      primaryContainer: const Color(0xFFD9E3BF),
      onPrimaryContainer: const Color(0xFF33410F),
      secondaryContainer: const Color(0xFFE1E7D2),
      onSecondaryContainer: const Color(0xFF46542A),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Helvetica Neue',
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      canvasColor: scaffold,
      dividerColor: scheme.outlineVariant,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: surfaceHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
        filled: true,
        fillColor: const Color(0xFFF5F7EE),
        labelStyle: const TextStyle(color: Color(0xFF728059)),
        hintStyle: const TextStyle(color: Color(0xFF9BA78A)),
        prefixIconColor: const Color(0xFF728059),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: const BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      chipTheme: const ChipThemeData(showCheckmark: false),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: outlineVariant,
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: primary,
        ),
        labelColor: scheme.onPrimary,
        unselectedLabelColor: const Color(0xFF839067),
      ),
      iconTheme: const IconThemeData(color: onSurface),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: Color(0xFF56643A)),
        bodyMedium: TextStyle(color: Color(0xFF66734A)),
        bodySmall: TextStyle(color: Color(0xFF7E8966)),
        labelSmall: TextStyle(color: Color(0xFF7E8966)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ThemeData get dark {
    const scaffold = Color(0xFF455A16);
    const surface = Color(0xFF52681E);
    const surfaceHigh = Color(0xFF5E7428);
    const primary = Color(0xFFF5F7EE);
    const secondary = Color(0xFFD7DFC2);
    const onSurface = Color(0xFFF4F7EA);
    const outline = Color(0xFF7E9250);
    const outlineVariant = Color(0xFF647933);

    final scheme = const ColorScheme.dark(
      primary: primary,
      onPrimary: Color(0xFF34410F),
      secondary: secondary,
      onSecondary: Color(0xFF34410F),
      surface: surface,
      onSurface: onSurface,
      error: Color(0xFFFFB4A0),
      onError: Colors.white,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: Colors.black,
    ).copyWith(
      surfaceContainerHighest: const Color(0xFF6B8233),
      primaryContainer: const Color(0xFF748C39),
      onPrimaryContainer: const Color(0xFFF7F9F0),
      secondaryContainer: const Color(0xFF62772D),
      onSecondaryContainer: const Color(0xFFF1F5E7),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Helvetica Neue',
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      canvasColor: scaffold,
      dividerColor: scheme.outlineVariant,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: surfaceHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: primary, width: 1.4),
        ),
        filled: true,
        fillColor: const Color(0xFF4A601A),
        labelStyle: const TextStyle(color: Color(0xFFD7DFC2)),
        hintStyle: const TextStyle(color: Color(0xFFBDCAA0)),
        prefixIconColor: const Color(0xFFD7DFC2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: const BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      chipTheme: const ChipThemeData(showCheckmark: false),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Color(0xFF34410F),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: outlineVariant,
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: const Color(0xFFF4F7EA).withValues(alpha: 0.18),
        ),
        labelColor: onSurface,
        unselectedLabelColor: const Color(0xFFD5DDBE),
      ),
      iconTheme: const IconThemeData(color: onSurface),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: Color(0xFFE6ECD7)),
        bodyMedium: TextStyle(color: Color(0xFFD9E1C5)),
        bodySmall: TextStyle(color: Color(0xFFC0CBA5)),
        labelSmall: TextStyle(color: Color(0xFFC0CBA5)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
