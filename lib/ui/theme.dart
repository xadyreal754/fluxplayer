import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData build(Brightness b, ColorScheme? system, {bool amoled = false}) {
    final dark = b == Brightness.dark;
    var cs = system ??
        ColorScheme.fromSeed(seedColor: const Color(0xFF7C5CFF), brightness: b).copyWith(
          // Светлая — белая, тёмная — тёмно-серая
          surface: dark ? const Color(0xFF1B1B1D) : Colors.white,
          surfaceContainerLowest: dark ? const Color(0xFF161618) : Colors.white,
          surfaceContainerLow: dark ? const Color(0xFF202023) : const Color(0xFFF7F7F8),
          surfaceContainer: dark ? const Color(0xFF252528) : const Color(0xFFF1F1F3),
          surfaceContainerHigh: dark ? const Color(0xFF2D2D31) : const Color(0xFFEBEBEE),
          surfaceContainerHighest: dark ? const Color(0xFF363639) : const Color(0xFFE4E4E8),
        );
    if (dark && amoled) {
      // AMOLED: чисто чёрный фон, карточки чуть светлее
      cs = cs.copyWith(
        surface: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF0A0A0B),
        surfaceContainer: const Color(0xFF111113),
        surfaceContainerHigh: const Color(0xFF19191C),
        surfaceContainerHighest: const Color(0xFF222226),
      );
    }
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: cs.surface,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: cs.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: cs.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurface)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainerHigh,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      ),
    );
  }
}
