import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

abstract final class AppTheme {
  /// Thème Material construit sur une palette (claire ou sombre).
  static ThemeData of(AppPalette p) {
    final dark = p.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      fontFamily: AppText.family,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.primary,
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: Colors.white,
        surface: p.background,
        onSurface: p.ink,
        error: p.danger,
      ),
      scaffoldBackgroundColor: p.background,
      dividerColor: p.border,
    );

    return base.copyWith(
      textSelectionTheme: TextSelectionThemeData(cursorColor: p.primary),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF3A3547) : p.ink,
        contentTextStyle: AppText.medium(13, color: Colors.white),
      ),
      dialogTheme: DialogThemeData(backgroundColor: p.surface),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        isDense: true,
        contentPadding: const EdgeInsets.all(14),
        hintStyle: AppText.regular(14, color: p.muted),
        errorStyle: AppText.medium(11, color: p.danger),
        border: _border(p.border),
        enabledBorder: _border(p.border),
        focusedBorder: _border(p.primary, width: 1.5),
        errorBorder: _border(p.danger),
        focusedErrorBorder: _border(p.danger, width: 1.5),
      ),
    );
  }

  /// Thème clair de la maquette (utilisé aussi par les tests).
  static ThemeData light() => of(AppPalette.light);

  static OutlineInputBorder _border(Color color, {double width = 1}) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );
}
