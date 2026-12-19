import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors — never change across themes
  static const Color brandColor = Color(0xFF6366F1);
  static const Color brandDeepColor = Color(0xFF4F46E5);

  // Status Colors
  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color dangerColor = Color(0xFFEF4444);

  /// Computes crisp status/navigation bar icon brightness from surface luminance.
  static SystemUiOverlayStyle overlayStyleForSurface(
    Color topSurfaceColor, {
    Color? bottomSurfaceColor,
  }) {
    final topIsLight =
        ThemeData.estimateBrightnessForColor(topSurfaceColor) == Brightness.light;
    final bottomIsLight = ThemeData.estimateBrightnessForColor(
          bottomSurfaceColor ?? topSurfaceColor,
        ) ==
        Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: topIsLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: topIsLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          bottomIsLight ? Brightness.dark : Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static SystemUiOverlayStyle overlayStyleForTheme(ThemeData theme) {
    return overlayStyleForSurface(
      theme.scaffoldBackgroundColor,
      bottomSurfaceColor: theme.scaffoldBackgroundColor,
    );
  }

  static TextTheme _textTheme(Color primaryText, Color secondaryText) {
    return GoogleFonts.plusJakartaSansTextTheme().copyWith(
      displayLarge: GoogleFonts.plusJakartaSans(color: primaryText, fontWeight: FontWeight.bold),
      displayMedium: GoogleFonts.plusJakartaSans(color: primaryText, fontWeight: FontWeight.bold),
      titleLarge: GoogleFonts.plusJakartaSans(color: primaryText, fontWeight: FontWeight.w700),
      titleMedium: GoogleFonts.plusJakartaSans(color: primaryText, fontWeight: FontWeight.w600),
      bodyLarge: GoogleFonts.plusJakartaSans(color: primaryText),
      bodyMedium: GoogleFonts.plusJakartaSans(color: primaryText),
      bodySmall: GoogleFonts.plusJakartaSans(color: secondaryText),
      labelSmall: GoogleFonts.plusJakartaSans(color: secondaryText),
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color scaffoldBg,
    required Color surface,
    required Color cardBg,
    required Color primaryText,
    required Color secondaryText,
    required Color border,
    required Color divider,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: brandColor,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: brandColor,
        onPrimary: Colors.white,
        secondary: brandDeepColor,
        onSecondary: Colors.white,
        error: dangerColor,
        onError: Colors.white,
        surface: surface,
        onSurface: primaryText,
        surfaceContainer: cardBg,
        surfaceContainerHighest: cardBg,
        outline: border,
        outlineVariant: divider,
      ),
      scaffoldBackgroundColor: scaffoldBg,
      cardColor: cardBg,
      dividerColor: divider,
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      textTheme: _textTheme(primaryText, secondaryText),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: secondaryText, fontWeight: FontWeight.w400),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: brandColor, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: dangerColor)),
      ),
      dividerTheme: DividerThemeData(color: divider, space: 1, thickness: 1),
      iconTheme: IconThemeData(color: primaryText),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: primaryText,
        elevation: 0,
        systemOverlayStyle: overlayStyleForSurface(scaffoldBg),
        iconTheme: IconThemeData(color: primaryText),
        titleTextStyle: GoogleFonts.plusJakartaSans(color: primaryText, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scaffoldBg,
        selectedItemColor: brandColor,
        unselectedItemColor: secondaryText,
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1F2937),
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ─── Light White (Material You) ───────────────────────────────────────────
  static ThemeData get lightWhite => _buildTheme(
        brightness: Brightness.light,
        scaffoldBg: const Color(0xFFF9FAFB),
        surface: Colors.white,
        cardBg: Colors.white,
        primaryText: const Color(0xFF111827),
        secondaryText: const Color(0xFF6B7280),
        border: const Color(0xFFE5E7EB),
        divider: const Color(0xFFE5E7EB),
      );

  // ─── Light Cream ──────────────────────────────────────────────────────────
  static ThemeData get lightCream => _buildTheme(
        brightness: Brightness.light,
        scaffoldBg: const Color(0xFFF5EEDB), // Warm light cream canvas
        surface: const Color(0xFFFFFDF8),    // Warm ivory container surface
        cardBg: const Color(0xFFFFFDF8),     // Warm ivory card
        primaryText: const Color(0xFF2E2415),// Deep warm espresso text
        secondaryText: const Color(0xFF7D705C), // Warm muted text
        border: const Color(0xFFDECFA8),    // Distinct warm outline so cards pop crisply
        divider: const Color(0xFFEADBCE),   // Warm subtle divider
      );

  // ─── Dark Grey ────────────────────────────────────────────────────────────
  static ThemeData get darkGrey => _buildTheme(
        brightness: Brightness.dark,
        scaffoldBg: const Color(0xFF18181B),   // zinc-900
        surface: const Color(0xFF27272A),       // zinc-800
        cardBg: const Color(0xFF27272A),
        primaryText: const Color(0xFFF4F4F5),   // zinc-100
        secondaryText: const Color(0xFFA1A1AA), // zinc-400
        border: const Color(0xFF3F3F46),        // zinc-700
        divider: const Color(0xFF3F3F46),
      );

  // ─── AMOLED Pitch Black ───────────────────────────────────────────────────
  static ThemeData get darkAmoled => _buildTheme(
        brightness: Brightness.dark,
        scaffoldBg: Colors.black,
        surface: const Color(0xFF0D0D0D),
        cardBg: const Color(0xFF141414),
        primaryText: const Color(0xFFF4F4F5),
        secondaryText: const Color(0xFF71717A),
        border: const Color(0xFF27272A),
        divider: const Color(0xFF1F1F1F),
      );

  static ThemeData getTheme(String id) {
    switch (id) {
      case 'light_cream':  return lightCream;
      case 'dark_grey':    return darkGrey;
      case 'dark_amoled':  return darkAmoled;
      case 'light_white':
      default:             return lightWhite;
    }
  }

  // Keep backwards compat
  static ThemeData get lightTheme => lightWhite;
}
