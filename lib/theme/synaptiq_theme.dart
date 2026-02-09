import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Synaptiq — "Where concepts connect."
/// Futuristic, professional dark theme with glassmorphism and electric accents.
class SynaptiqTheme {
  SynaptiqTheme._();

  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------
  static const String appName = 'Synaptiq';
  static const String tagline = 'Where concepts connect.';

  static const List<String> categoryChips = [
    '11+',
    'Key Stage 2',
    'Key Stage 3',
    'GCSE',
    'A-Level',
    'IB',
    'Scottish Highers',
    'Interest',
  ];

  // ---------------------------------------------------------------------------
  // Futuristic color palette (dark-first)
  // ---------------------------------------------------------------------------
  static const Color backgroundDark = Color(0xFF0A0E21);
  static const Color surfaceDark = Color(0xFF12182E);
  static const Color surfaceElevated = Color(0xFF1A2142);
  static const Color surfaceGlass = Color(0x1AFFFFFF);
  static const Color borderSubtle = Color(0x1FFFFFFF);
  static const Color borderGlow = Color(0x4D00E5FF);

  static const Color primary = Color(0xFF00D4AA);
  static const Color primaryDim = Color(0xFF00A884);
  static const Color accent = Color(0xFF00B8E6);
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color accentPurple = Color(0xFF7C4DFF);

  static const Color textPrimary = Color(0xFFF0F4FC);
  static const Color textSecondary = Color(0xB3F0F4FC);
  static const Color textMuted = Color(0x80F0F4FC);
  static const Color placeholderGrey = Color(0xFF6B7A99);

  static const Color success = Color(0xFF00E676);
  static const Color warning = Color(0xFFFFB74D);
  static const Color error = Color(0xFFFF5252);

  // Legacy aliases (map to new palette)
  static const Color primaryLight = surfaceElevated;
  static const Color surface = surfaceDark;
  static const Color accentLight = accentCyan;
  static const Color iconMuted = textMuted;
  static const Color cardBorder = borderSubtle;
  static const Color checkGreen = success;
  static const Color white = textPrimary;
  static const Color white70 = textSecondary;
  static const Color headerBackground = surfaceDark;
  static const Color primaryBackground = backgroundDark;
  static const Color chipBackground = surfaceElevated;
  static const Color inputMethodBackground = surfaceElevated;
  static const Color generateButton = primary;

  // ---------------------------------------------------------------------------
  // Typography
  // ---------------------------------------------------------------------------
  static TextStyle get displayLarge => GoogleFonts.orbitron(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: textPrimary,
      );
  static TextStyle get displayMedium => GoogleFonts.orbitron(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: textPrimary,
      );
  static TextStyle get headlineStyle => GoogleFonts.orbitron(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: textPrimary,
      );
  static TextStyle get titleStyle => GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      );
  static TextStyle get bodyStyle => GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: textPrimary,
      );
  static TextStyle get labelStyle => GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textSecondary,
      );

  // ---------------------------------------------------------------------------
  // ThemeData
  // ---------------------------------------------------------------------------
  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? backgroundDark : const Color(0xFFF5F7FC);
    final surface = isDark ? surfaceDark : Colors.white;
    final onSurface = isDark ? textPrimary : const Color(0xFF1A1F36);
    final primaryColor = primary;
    final onPrimary = const Color(0xFF0A0E21);

    final baseTextTheme = ThemeData(brightness: brightness).textTheme;
    final textTheme = GoogleFonts.dmSansTextTheme(baseTextTheme).copyWith(
      displayLarge: GoogleFonts.orbitron(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      displayMedium: GoogleFonts.orbitron(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      headlineMedium: GoogleFonts.orbitron(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleLarge: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 14,
        height: 1.45,
        color: onSurface,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primaryColor,
        onPrimary: onPrimary,
        secondary: accent,
        onSecondary: onPrimary,
        surface: surface,
        onSurface: onSurface,
        error: error,
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? surfaceDark : surface,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 2,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: isDark ? surfaceDark : surface,
          systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        ),
        titleTextStyle: GoogleFonts.orbitron(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: isDark ? surfaceElevated : surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: borderGlow),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? surfaceElevated : const Color(0xFFEEF1F8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? borderSubtle : const Color(0xFFD0D5E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.dmSans(color: placeholderGrey, fontSize: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? surfaceElevated : const Color(0xFFE8ECF4),
        selectedColor: primaryColor.withValues(alpha: 0.25),
        labelStyle: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? borderSubtle : const Color(0xFFE0E4EC),
        thickness: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? surfaceDark : surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? surfaceDark : surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.orbitron(fontSize: 18, fontWeight: FontWeight.w600, color: onSurface),
        contentTextStyle: GoogleFonts.dmSans(fontSize: 14, color: onSurface),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? surfaceElevated : const Color(0xFF1A1F36),
        contentTextStyle: GoogleFonts.dmSans(color: textPrimary, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primaryColor,
        unselectedLabelColor: textMuted,
        indicatorColor: primaryColor,
        labelStyle: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );
  }
}
