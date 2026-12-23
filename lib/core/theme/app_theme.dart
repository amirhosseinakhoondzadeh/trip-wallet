import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

/// Brand colours. Lagoon is the primary, sunset the accent, sand the
/// light background and ink the dark one.
abstract final class AppColors {
  static const lagoon = Color(0xFF0E7C86);
  static const sunset = Color(0xFFF26B4F);
  static const sand = Color(0xFFFBF7F2);
  static const ink = Color(0xFF0E1726);
}

abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.lagoon,
      brightness: brightness,
      tertiary: isDark ? const Color(0xFFFF9F86) : const Color(0xFFC4462C),
    );
    final scheme = base.copyWith(
      primary: isDark ? const Color(0xFF6FD3DC) : AppColors.lagoon,
      surface: isDark ? AppColors.ink : AppColors.sand,
      surfaceContainerLow: isDark ? const Color(0xFF162133) : Colors.white,
      surfaceContainer: isDark
          ? const Color(0xFF1B2840)
          : const Color(0xFFF3EEE7),
    );
    final text = ThemeData(colorScheme: scheme).textTheme;
    final textTheme = text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: text.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 1,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark ? const Color(0xFF243350) : const Color(0xFFEDE6DC),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      // Sunset, deep enough in light mode for white text to read at 4.5:1
      // or more (the brand sunset itself is only 3:1). In dark mode the
      // light sunset with dark text.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isDark
            ? scheme.tertiary
            : readableOn(Colors.white, AppColors.sunset),
        foregroundColor: isDark
            ? readableOn(scheme.tertiary, scheme.onTertiary)
            : Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainer,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? const Color(0xFF243350) : const Color(0xFFEDE6DC),
      ),
    );
  }
}

/// A gradient for each trip, picked from its id so a trip keeps its colour.
abstract final class TripColors {
  static const _gradients = [
    [Color(0xFF2D6A4F), Color(0xFF1B4332)],
    [Color(0xFF0E7C86), Color(0xFF0B4F6C)],
    [Color(0xFF7B2D8B), Color(0xFF4A1F6B)],
    [Color(0xFF3D5A98), Color(0xFF1D2D5C)],
    [Color(0xFFB5651D), Color(0xFF7A3E12)],
    [Color(0xFFD1495B), Color(0xFF8E3B6B)],
    [Color(0xFF1B6CA8), Color(0xFF123F6B)],
  ];

  static LinearGradient gradientFor(String id) {
    // FNV-1a over the id's bytes: stable across runs and devices.
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
    }
    final colors = _gradients[hash % _gradients.length];
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    );
  }
}
