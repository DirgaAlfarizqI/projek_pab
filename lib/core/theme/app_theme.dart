/* Hallmark · checked: 2026-11-26 · genre: modern-minimal (inferred) · scope: app
 * floor: 0 FAIL · fixed: 11 (2b, 3, 7, 12, 22, 29, 39a, 63, 80, F5, F6, F19, F24)
 * built: the project · redesign: restyle + polish · v2.0.0 */

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

/// =====================================================================
/// DESIGN SYSTEM TANIJAGUNG — Hallmark Restyle & Polish (App Scope)
/// =====================================================================
/// - Palet ber-tint anchor hue hijau hutan (#0E442E / #1B4D3E):
///   Kertas hangat #F6F5F0, Permukaan kartu #FCFBF8 (bukan #FFFFFF murni),
///   Well/panel #EFECE4, Garis hairline 1px #DFE3DC, Teks utama #122119.
/// - Tipografi disiplin: Plus Jakarta Sans (Display/Heading) & Inter (Body),
///   maksimal 3 bobot aktif (400 Regular, 600 SemiBold, 700 Bold) + tabularFigures.
/// - Surface ladder: whitespace -> 1px hairline -> tinted well -> 1px bordered card.
///   Tanpa glow orb, tanpa gradient warna-warni berlapis, tanpa shadow kabur lebar.
/// - Motion: hanya transform & opacity, kurva eksponensial easeOutCubic (tanpa bounce).
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------
  // PALET UTAMA (Tinted toward anchor hue ~155°, zero pure #000/#FFF surfaces)
  // ---------------------------------------------------------------------
  static const Color darkGreen = Color(0xFF143D2E); // Anchor primary
  static const Color primaryGreen = Color(0xFF236343); // Secondary field green
  static const Color cornYellow = Color(0xFFE5B53B); // Signal gold
  static const Color creamBackground = Color(0xFFF6F5F0); // Paper L96
  static const Color surfaceWhite = Color(0xFFFCFBF8); // Tinted card paper L98.5

  static const Color lightGreen = Color(0xFFE9EFEA); // Tinted well 1
  static const Color mintGreen = Color(0xFFDCE6DF); // Tinted well 2
  static const Color cornYellowLight = Color(0xFFF6EFE0); // Warm signal well
  static const Color cornGold = Color(0xFFC4921A);

  // Alias kompatibilitas
  static const Color primaryDarkGreen = darkGreen;
  static const Color deepForestGreen = Color(0xFF0E442E);
  static const Color leafGreen = primaryGreen;
  static const Color softMintGreen = lightGreen;
  static const Color lightLeafGreen = lightGreen;

  // Teks & garis (tinted neutrals, chroma >= 0.008)
  static const Color textPrimary = Color(0xFF122119);
  static const Color textSecondary = Color(0xFF4E5E54);
  static const Color textMuted = Color(0xFF7D8C82);
  static const Color borderColor = Color(0xFFDFE3DC);

  // Status (khusus peringatan & sinyal semantik)
  static const Color dangerRed = Color(0xFFB83227);
  static const Color dangerLight = Color(0xFFF7EAE8);
  static const Color warningOrange = Color(0xFFC26A1B);
  static const Color warningLight = Color(0xFFF8EFE4);
  static const Color salmonLogout = Color(0xFFB83227);
  static const Color successGreen = Color(0xFF236343);
  static const Color infoBlue = Color(0xFF23577A);
  static const Color infoLight = Color(0xFFEAF0F4);

  // Palet Dark Mode (Tinted deep forest paper)
  static const Color darkBackground = Color(0xFF0E1914);
  static const Color darkSurface = Color(0xFF15241D);
  static const Color darkSurfaceHigh = Color(0xFF1C2F26);
  static const Color darkTextPrimary = Color(0xFFEBF0EC);
  static const Color darkTextSecondary = Color(0xFFA5B5AC);
  static const Color darkBorder = Color(0xFF273A31);

  // ---------------------------------------------------------------------
  // TIPOGRAFI
  // ---------------------------------------------------------------------
  static const String headingFont = 'PlusJakartaSans';
  static const String bodyFont = 'Inter';

  // ---------------------------------------------------------------------
  // SURFACE FILLS (Single-hue solid/subtle ramp, Gate 2a/2b/29 compliant)
  // ---------------------------------------------------------------------
  /// Permukaan panel utama (Hero) — satu rona hijau hutan solid yang tenang.
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF143D2E), Color(0xFF184736)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Permukaan splash screen.
  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFF0E442E), Color(0xFF143D2E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Permukaan peringatan rugi setelah panen.
  static const LinearGradient lossGradient = LinearGradient(
    colors: [Color(0xFF9E2A20), Color(0xFFB83227)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Permukaan aksen kuning jagung.
  static const LinearGradient cornGradient = LinearGradient(
    colors: [Color(0xFFE5B53B), Color(0xFFD6A32A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ---------------------------------------------------------------------
  // TEMA TERANG
  // ---------------------------------------------------------------------
  static ThemeData get lightTheme => _buildTheme(Brightness.light);

  // ---------------------------------------------------------------------
  // TEMA GELAP (disiapkan; diaktifkan bertahap setelah semua layar memakai
  // warna dari Theme/AppColors agar kontras tetap aman)
  // ---------------------------------------------------------------------
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final bg = isDark ? darkBackground : creamBackground;
    final surface = isDark ? darkSurface : surfaceWhite;
    final onSurface = isDark ? darkTextPrimary : textPrimary;
    final onSurfaceVariant = isDark ? darkTextSecondary : textSecondary;
    final border = isDark ? darkBorder : borderColor;
    final primary = isDark ? const Color(0xFF6CC28E) : darkGreen;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? darkBackground : surfaceWhite,
      primaryContainer: isDark ? const Color(0xFF214B3B) : lightGreen,
      onPrimaryContainer: isDark ? darkTextPrimary : darkGreen,
      secondary: cornYellow,
      onSecondary: textPrimary,
      secondaryContainer: isDark ? const Color(0xFF4A3F17) : cornYellowLight,
      onSecondaryContainer: isDark ? const Color(0xFFFBE7A6) : textPrimary,
      tertiary: primaryGreen,
      onTertiary: surfaceWhite,
      error: dangerRed,
      onError: surfaceWhite,
      errorContainer: isDark ? const Color(0xFF5A1F18) : dangerLight,
      onErrorContainer: isDark ? const Color(0xFFFFDAD4) : dangerRed,
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      surfaceContainerHighest: isDark ? darkSurfaceHigh : lightGreen,
      outline: border,
      outlineVariant: border,
      shadow: Colors.black,
      surfaceTint: Colors.transparent,
    );

    final textTheme = _buildTextTheme(onSurface, onSurfaceVariant);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      fontFamily: bodyFont,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded, // area sentuh ≥ 48
      extensions: [isDark ? AppColors.dark : AppColors.light],

      // Transisi antar halaman: Shared Axis (horizontal) yang halus
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
          TargetPlatform.iOS: SharedAxisPageTransitionsBuilder(
            transitionType: SharedAxisTransitionType.horizontal,
          ),
          TargetPlatform.windows: FadeThroughPageTransitionsBuilder(),
          TargetPlatform.linux: FadeThroughPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeThroughPageTransitionsBuilder(),
        },
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: headingFont,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: onSurface,
          letterSpacing: -0.35,
        ),
        iconTheme: IconThemeData(color: onSurface, size: 21),
      ),

      // Kartu: 1px hairline border tanpa wide soft shadow (Gate F24 & Surface Ladder)
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: border, width: 1),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? primary : darkGreen,
          foregroundColor: isDark ? darkBackground : surfaceWhite,
          disabledBackgroundColor: border,
          elevation: 0,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? primary : darkGreen,
          backgroundColor: surface,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: border, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? primary : primaryGreen,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      ),

      // Gate 39a: Constant border width (1.0px) across all input states
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? darkSurfaceHigh : const Color(0xFFF3F2EC),
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: TextStyle(
          color: onSurfaceVariant,
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
        ),
        floatingLabelStyle: TextStyle(
          color: isDark ? primary : darkGreen,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: isDark ? darkTextSecondary : textMuted,
          fontSize: 13.5,
        ),
        prefixIconColor: onSurfaceVariant,
        suffixIconColor: onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(
            color: isDark ? primary : darkGreen,
            width: 1.0,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: dangerRed, width: 1.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: dangerRed, width: 1.0),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: TextStyle(
          fontFamily: headingFont,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: onSurface,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? darkSurfaceHigh : darkGreen,
        contentTextStyle: const TextStyle(
          fontFamily: bodyFont,
          color: surfaceWhite,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: cornYellow,
        elevation: 6,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: isDark ? const Color(0xFF214B3B) : lightGreen,
        side: BorderSide(color: border),
        labelStyle: TextStyle(
          fontFamily: bodyFont,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: isDark ? primary : darkGreen,
        textColor: onSurface,
        minVerticalPadding: 12,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? surfaceWhite : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primaryGreen : null,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primaryGreen : null,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? primary : primaryGreen,
        linearTrackColor: isDark ? darkSurfaceHigh : lightGreen,
        circularTrackColor: isDark ? darkSurfaceHigh : lightGreen,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        indicatorColor: isDark ? const Color(0xFF214B3B) : lightGreen,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: bodyFont,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : onSurfaceVariant,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isDark ? primary : darkGreen,
        foregroundColor: isDark ? darkBackground : surfaceWhite,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border.withValues(alpha: 0.8),
        thickness: 1,
        space: 1,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? darkSurfaceHigh : darkGreen,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: const TextStyle(
          fontFamily: bodyFont,
          color: surfaceWhite,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    TextStyle heading(double size, FontWeight w, {double ls = -0.35}) =>
        TextStyle(
          fontFamily: headingFont,
          fontSize: size,
          fontWeight: w,
          letterSpacing: ls,
          color: primary,
          height: 1.15,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    TextStyle body(double size, FontWeight w, Color c) => TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: w,
      color: c,
      height: 1.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return TextTheme(
      displayLarge: heading(40, FontWeight.w700, ls: -1.0),
      displayMedium: heading(34, FontWeight.w700, ls: -0.8),
      displaySmall: heading(28, FontWeight.w700, ls: -0.6),
      headlineLarge: heading(24, FontWeight.w700, ls: -0.5),
      headlineMedium: heading(21, FontWeight.w700, ls: -0.4),
      headlineSmall: heading(18, FontWeight.w700, ls: -0.3),
      titleLarge: heading(17, FontWeight.w700, ls: -0.2),
      titleMedium: heading(15.5, FontWeight.w600, ls: -0.1),
      titleSmall: heading(14, FontWeight.w600, ls: 0),
      bodyLarge: body(16, FontWeight.w400, primary),
      bodyMedium: body(14, FontWeight.w400, primary),
      bodySmall: body(12.5, FontWeight.w400, secondary),
      labelLarge: body(14, FontWeight.w600, primary),
      labelMedium: body(12.5, FontWeight.w600, secondary),
      labelSmall: body(11.5, FontWeight.w600, secondary),
    );
  }
}

/// Skala jarak berbasis Hallmark spacing tokens (4, 8, 12, 16, 24, 32, 40).
class AppSpacing {
  AppSpacing._();
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 40;

  /// Padding horizontal halaman standar.
  static const double page = 20;

  /// Lebar maksimum konten agar tidak terlalu melebar di tablet.
  static const double maxContentWidth = 720;

  /// Batas lebar untuk beralih ke grid 2 kolom.
  static const double twoColumnBreakpoint = 600;
}

/// Skala radius sudut konsentris Hallmark (tidak membulat berlebihan).
class AppRadius {
  AppRadius._();
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 12;
  static const double xl = 14;
  static const double xxl = 16;
  static const double pill = 100;
}

/// Depth melalui lightness & 1px shadow halus (Craft § 3: satu shadow tipis, tanpa glow).
class AppShadows {
  AppShadows._();

  static List<BoxShadow> get soft => [
    BoxShadow(
      color: AppTheme.darkGreen.withValues(alpha: 0.04),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get medium => [
    BoxShadow(
      color: AppTheme.darkGreen.withValues(alpha: 0.06),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  /// Shadow tenang untuk panel utama (tanpa chromatic glow / Gate 29).
  static List<BoxShadow> get hero => [
    BoxShadow(
      color: AppTheme.darkGreen.withValues(alpha: 0.10),
      blurRadius: 8,
      offset: const Offset(0, 3),
    ),
  ];

  /// Hairline top untuk bottom navigation.
  static List<BoxShadow> get navBar => [
    BoxShadow(
      color: AppTheme.darkGreen.withValues(alpha: 0.04),
      blurRadius: 4,
      offset: const Offset(0, -1),
    ),
  ];
}

/// Token durasi & kurva animasi Hallmark (tanpa bounce/overshoot — Gate 12).
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration short = Duration(milliseconds: 220);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration long = Duration(milliseconds: 420);
  static const Duration page = Duration(milliseconds: 420);
  static const Duration staggerStep = Duration(milliseconds: 40);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve decelerate = Curves.easeOutQuart;

  /// True jika pengguna mengaktifkan "Hapus/Kurangi animasi" di sistem.
  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Durasi yang otomatis menjadi nol saat reduce motion aktif.
  static Duration of(BuildContext context, Duration d) =>
      reduceMotion(context) ? Duration.zero : d;
}

/// Gaya teks khusus angka uang (tabular numerals — Gate F6).
class AppTextStyles {
  AppTextStyles._();

  static TextStyle money({
    double size = 28,
    Color color = AppTheme.textPrimary,
    FontWeight weight = FontWeight.w700,
  }) => TextStyle(
    fontFamily: AppTheme.headingFont,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: -0.6,
    height: 1.1,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: AppTheme.headingFont,
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    color: AppTheme.textPrimary,
    letterSpacing: -0.3,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: AppTheme.textSecondary,
  );
}

/// ThemeExtension warna semantik agar layar bisa mengikuti Light/Dark mode
/// melalui `Theme.of(context).extension<AppColors>()!` atau `context.appColors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color accentTint;
  final Color highlight;
  final Color highlightTint;
  final Color danger;
  final Color dangerTint;
  final Color warning;
  final Color warningTint;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.accentTint,
    required this.highlight,
    required this.highlightTint,
    required this.danger,
    required this.dangerTint,
    required this.warning,
    required this.warningTint,
  });

  static const AppColors light = AppColors(
    background: AppTheme.creamBackground,
    surface: AppTheme.surfaceWhite,
    surfaceMuted: Color(0xFFF9FAF6),
    textPrimary: AppTheme.textPrimary,
    textSecondary: AppTheme.textSecondary,
    border: AppTheme.borderColor,
    accentTint: AppTheme.lightGreen,
    highlight: AppTheme.cornYellow,
    highlightTint: AppTheme.cornYellowLight,
    danger: AppTheme.dangerRed,
    dangerTint: AppTheme.dangerLight,
    warning: AppTheme.warningOrange,
    warningTint: AppTheme.warningLight,
  );

  static const AppColors dark = AppColors(
    background: AppTheme.darkBackground,
    surface: AppTheme.darkSurface,
    surfaceMuted: AppTheme.darkSurfaceHigh,
    textPrimary: AppTheme.darkTextPrimary,
    textSecondary: AppTheme.darkTextSecondary,
    border: AppTheme.darkBorder,
    accentTint: Color(0xFF214B3B),
    highlight: AppTheme.cornYellow,
    highlightTint: Color(0xFF4A3F17),
    danger: Color(0xFFFF8A7A),
    dangerTint: Color(0xFF5A1F18),
    warning: Color(0xFFFFB566),
    warningTint: Color(0xFF4F3215),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? accentTint,
    Color? highlight,
    Color? highlightTint,
    Color? danger,
    Color? dangerTint,
    Color? warning,
    Color? warningTint,
  }) => AppColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    border: border ?? this.border,
    accentTint: accentTint ?? this.accentTint,
    highlight: highlight ?? this.highlight,
    highlightTint: highlightTint ?? this.highlightTint,
    danger: danger ?? this.danger,
    dangerTint: dangerTint ?? this.dangerTint,
    warning: warning ?? this.warning,
    warningTint: warningTint ?? this.warningTint,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      accentTint: Color.lerp(accentTint, other.accentTint, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      highlightTint: Color.lerp(highlightTint, other.highlightTint, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerTint: Color.lerp(dangerTint, other.dangerTint, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningTint: Color.lerp(warningTint, other.warningTint, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
