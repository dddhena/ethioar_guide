import 'package:flutter/material.dart';

/// Refined sky-sapphire & Lalibela terracotta palette harmonized with the EthioAR Guide logo.
abstract final class EthioColors {
  // Brand & heritage light palette
  static const cream = Color(0xFFF6F8FC);
  static const sand = Color(0xFFECF1F8);
  static const stone = Color(0xFF7D6B5D);
  static const earth = Color(0xFF5C4030);
  static const brandDeep = Color(0xFF063A8A);
  static const forest = Color(0xFF0B5DC2);
  static const forestLight = Color(0xFF1E8EF8);
  static const skyAccent = Color(0xFF42B4FF);
  static const terracotta = Color(0xFFD96232);
  static const slate = Color(0xFF0E6BA8);
  static const charcoal = Color(0xFF111827);
  static const muted = Color(0xFF64748B);
  static const divider = Color(0xFFE2E8F0);
  static const cardShadow = Color(0x10063A8A);

  // Midnight-sapphire dark palette
  static const darkBg = Color(0xFF0B1220);
  static const darkSurface = Color(0xFF111B2E);
  static const darkCard = Color(0xFF162238);
  static const darkOutline = Color(0xFF253654);
  static const darkText = Color(0xFFF1F5F9);
  static const darkMuted = Color(0xFF94A3B8);

  // Semantic accents
  static const emergency = Color(0xFFDC2626);
  static const recommendation = Color(0xFF7C3AED);
  static const providerBlue = Color(0xFF0284C7);
  static const guideGreen = Color(0xFF0F766E);
  static const adminGold = Color(0xFFD4A12A);
  static const gold = Color(0xFFD4A12A);
  static const goldBright = Color(0xFFFBBF24);
}

ThemeData buildEthioTheme() {
  final colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: EthioColors.forest,
    onPrimary: Colors.white,
    primaryContainer: EthioColors.forest.withValues(alpha: 0.10),
    onPrimaryContainer: EthioColors.brandDeep,
    secondary: EthioColors.terracotta,
    onSecondary: Colors.white,
    secondaryContainer: EthioColors.terracotta.withValues(alpha: 0.10),
    onSecondaryContainer: EthioColors.terracotta,
    tertiary: EthioColors.guideGreen,
    onTertiary: Colors.white,
    tertiaryContainer: EthioColors.guideGreen.withValues(alpha: 0.10),
    onTertiaryContainer: EthioColors.guideGreen,
    surface: EthioColors.cream,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFF1F5FB),
    surfaceContainer: EthioColors.sand,
    onSurface: EthioColors.charcoal,
    onSurfaceVariant: EthioColors.muted,
    error: EthioColors.emergency,
    onError: Colors.white,
    outline: EthioColors.divider,
    outlineVariant: EthioColors.divider.withValues(alpha: 0.7),
    shadow: EthioColors.cardShadow,
  );

  final baseTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: EthioColors.cream,
    // Ethiopic script fallback so Amharic text renders on every device.
    fontFamilyFallback: const ['Noto Sans Ethiopic', 'Abyssinica SIL'],
  );

  final textTheme = _buildTextTheme(
    baseTheme.textTheme,
    headingColor: EthioColors.charcoal,
    bodyColor: EthioColors.charcoal,
    mutedColor: EthioColors.muted,
  );

  return baseTheme.copyWith(
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      backgroundColor: EthioColors.cream,
      foregroundColor: EthioColors.charcoal,
      centerTitle: false,
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: EthioColors.charcoal,
        letterSpacing: -0.3,
      ),
      iconTheme: const IconThemeData(color: EthioColors.charcoal, size: 22),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: EthioColors.forest,
        foregroundColor: Colors.white,
        disabledBackgroundColor: EthioColors.muted.withValues(alpha: 0.22),
        disabledForegroundColor: EthioColors.muted.withValues(alpha: 0.65),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: EthioColors.forest,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: EthioColors.forest,
        side: const BorderSide(color: EthioColors.divider, width: 1.4),
        backgroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: EthioColors.forest,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: EthioColors.divider.withValues(alpha: 0.8)),
      ),
      shadowColor: EthioColors.cardShadow,
    ),
    dividerTheme: const DividerThemeData(
      color: EthioColors.divider,
      thickness: 1,
      space: 24,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: textTheme.titleLarge,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: EthioColors.cream,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: EthioColors.charcoal,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      iconColor: EthioColors.forest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: EthioColors.forest,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: EthioColors.forest,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.divider, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.divider, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.forest, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.emergency, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.emergency, width: 1.8),
      ),
      prefixIconColor: EthioColors.muted,
      suffixIconColor: EthioColors.muted,
      hintStyle: const TextStyle(color: EthioColors.muted, fontSize: 14),
      labelStyle: const TextStyle(color: EthioColors.muted, fontSize: 14, fontWeight: FontWeight.w500),
      floatingLabelStyle: const TextStyle(color: EthioColors.forest, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: EthioColors.sand,
      disabledColor: EthioColors.sand.withValues(alpha: 0.5),
      selectedColor: EthioColors.forest.withValues(alpha: 0.12),
      secondarySelectedColor: EthioColors.forest.withValues(alpha: 0.12),
      labelStyle: const TextStyle(color: EthioColors.charcoal, fontSize: 12.5, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(color: EthioColors.forest, fontSize: 12.5, fontWeight: FontWeight.w700),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
      side: BorderSide.none,
      checkmarkColor: EthioColors.forest,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: EthioColors.forest.withValues(alpha: 0.12),
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final isSelected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? EthioColors.forest : EthioColors.muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final isSelected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 23,
          color: isSelected ? EthioColors.forest : EthioColors.muted,
        );
      }),
    ),
  );
}

ThemeData buildEthioDarkTheme() {
  final colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: EthioColors.forestLight,
    onPrimary: Colors.white,
    primaryContainer: EthioColors.forestLight.withValues(alpha: 0.18),
    onPrimaryContainer: const Color(0xFF93CCFF),
    secondary: EthioColors.terracotta,
    onSecondary: Colors.white,
    secondaryContainer: EthioColors.terracotta.withValues(alpha: 0.18),
    onSecondaryContainer: const Color(0xFFFDBA9C),
    tertiary: EthioColors.skyAccent,
    onTertiary: EthioColors.darkBg,
    tertiaryContainer: EthioColors.slate.withValues(alpha: 0.25),
    onTertiaryContainer: const Color(0xFFBAE6FD),
    surface: EthioColors.darkSurface,
    surfaceContainerLowest: EthioColors.darkBg,
    surfaceContainerLow: EthioColors.darkSurface,
    surfaceContainer: EthioColors.darkCard,
    onSurface: EthioColors.darkText,
    onSurfaceVariant: EthioColors.darkMuted,
    error: const Color(0xFFF87171),
    onError: Colors.white,
    outline: EthioColors.darkOutline,
    outlineVariant: EthioColors.darkOutline.withValues(alpha: 0.65),
    shadow: Colors.black54,
  );

  final baseTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: EthioColors.darkBg,
    fontFamilyFallback: const ['Noto Sans Ethiopic', 'Abyssinica SIL'],
  );

  final textTheme = _buildTextTheme(
    baseTheme.textTheme,
    headingColor: EthioColors.darkText,
    bodyColor: const Color(0xFFCBD5E1),
    mutedColor: EthioColors.darkMuted,
  );

  return baseTheme.copyWith(
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      backgroundColor: EthioColors.darkBg,
      foregroundColor: EthioColors.darkText,
      centerTitle: false,
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: EthioColors.darkText,
        letterSpacing: -0.3,
      ),
      iconTheme: const IconThemeData(color: EthioColors.darkText, size: 22),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: EthioColors.forestLight,
        foregroundColor: Colors.white,
        disabledBackgroundColor: EthioColors.darkOutline,
        disabledForegroundColor: EthioColors.darkMuted.withValues(alpha: 0.55),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: EthioColors.forestLight,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: EthioColors.darkText,
        backgroundColor: EthioColors.darkCard,
        side: const BorderSide(color: EthioColors.darkOutline, width: 1.4),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: EthioColors.skyAccent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: EthioColors.darkCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: EthioColors.darkOutline),
      ),
      shadowColor: Colors.black38,
    ),
    dividerTheme: const DividerThemeData(
      color: EthioColors.darkOutline,
      thickness: 1,
      space: 24,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: EthioColors.darkSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: EthioColors.darkOutline),
      ),
      titleTextStyle: textTheme.titleLarge,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: EthioColors.darkSurface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: EthioColors.darkSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: EthioColors.darkCard,
      contentTextStyle: const TextStyle(color: EthioColors.darkText, fontSize: 13.5, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: EthioColors.darkOutline),
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      iconColor: EthioColors.skyAccent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: EthioColors.skyAccent,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: EthioColors.forestLight,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: EthioColors.darkCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.darkOutline, width: 1.2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.darkOutline, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: EthioColors.forestLight, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFF87171), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFF87171), width: 1.8),
      ),
      prefixIconColor: EthioColors.darkMuted,
      suffixIconColor: EthioColors.darkMuted,
      hintStyle: const TextStyle(color: EthioColors.darkMuted, fontSize: 14),
      labelStyle: const TextStyle(color: EthioColors.darkMuted, fontSize: 14, fontWeight: FontWeight.w500),
      floatingLabelStyle: const TextStyle(color: EthioColors.skyAccent, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: EthioColors.darkCard,
      disabledColor: EthioColors.darkOutline,
      selectedColor: EthioColors.forestLight.withValues(alpha: 0.22),
      secondarySelectedColor: EthioColors.forestLight.withValues(alpha: 0.22),
      labelStyle: const TextStyle(color: EthioColors.darkText, fontSize: 12.5, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(color: Color(0xFF93CCFF), fontSize: 12.5, fontWeight: FontWeight.w700),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
      side: const BorderSide(color: EthioColors.darkOutline),
      checkmarkColor: EthioColors.skyAccent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: EthioColors.darkSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: EthioColors.forestLight.withValues(alpha: 0.22),
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final isSelected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? EthioColors.skyAccent : EthioColors.darkMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final isSelected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 23,
          color: isSelected ? EthioColors.skyAccent : EthioColors.darkMuted,
        );
      }),
    ),
  );
}

TextTheme _buildTextTheme(
  TextTheme base, {
  required Color headingColor,
  required Color bodyColor,
  required Color mutedColor,
}) {
  return base.copyWith(
    displaySmall: base.displaySmall?.copyWith(
      fontSize: 32,
      fontWeight: FontWeight.w800,
      color: headingColor,
      letterSpacing: -0.9,
      height: 1.12,
    ),
    headlineMedium: base.headlineMedium?.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      color: headingColor,
      letterSpacing: -0.7,
      height: 1.18,
    ),
    titleLarge: base.titleLarge?.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: headingColor,
      letterSpacing: -0.4,
      height: 1.25,
    ),
    titleMedium: base.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: headingColor,
      letterSpacing: -0.2,
    ),
    bodyLarge: base.bodyLarge?.copyWith(
      fontSize: 15,
      color: bodyColor,
      height: 1.5,
    ),
    bodyMedium: base.bodyMedium?.copyWith(
      fontSize: 13.5,
      color: mutedColor,
      height: 1.45,
    ),
    labelLarge: base.labelLarge?.copyWith(
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
      color: mutedColor,
    ),
  );
}

BoxDecoration ethioGlassCard({Color? tint, double radius = 20, bool isDark = false}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: isDark
        ? EthioColors.darkCard.withValues(alpha: 0.96)
        : Colors.white.withValues(alpha: 0.96),
    border: Border.all(
      color: isDark
          ? EthioColors.darkOutline
          : EthioColors.divider.withValues(alpha: 0.85),
    ),
    boxShadow: [
      BoxShadow(
        color: isDark ? Colors.black.withValues(alpha: 0.35) : EthioColors.cardShadow,
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
      if (!isDark)
        BoxShadow(
          color: (tint ?? EthioColors.forest).withValues(alpha: 0.05),
          blurRadius: 36,
          offset: const Offset(0, 14),
        ),
    ],
  );
}

/// Brightness-aware card decoration matching the EthioAR Guide theme.
BoxDecoration ethioSurfaceCard(BuildContext context, {Color? tint, double radius = 20}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return ethioGlassCard(tint: tint, radius: radius, isDark: isDark);
}
