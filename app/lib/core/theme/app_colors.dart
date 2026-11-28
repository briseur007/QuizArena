import 'package:material_ui/material_ui.dart';

/// Une palette complète : claire (maquette Figma) ou sombre.
final class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.primary,
    required this.primarySoft,
    required this.primaryMuted,
    required this.background,
    required this.surface,
    required this.segment,
    required this.border,
    required this.ink,
    required this.muted,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
  });

  final Brightness brightness;
  final Color primary;
  final Color primarySoft;
  final Color primaryMuted;
  final Color background;
  final Color surface;
  final Color segment;
  final Color border;
  final Color ink;
  final Color muted;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;

  /// Palette extraite de la maquette Figma QuizArena.
  static const light = AppPalette(
    brightness: Brightness.light,
    primary: Color(0xFF6544D8),
    primarySoft: Color(0xFFEFE9FC),
    primaryMuted: Color(0xFF7659DF),
    background: Color(0xFFFAF8F4),
    surface: Colors.white,
    segment: Color(0xFFEEEAF2),
    border: Color(0xFFE8E3ED),
    ink: Color(0xFF242035),
    muted: Color(0xFF766F83),
    success: Color(0xFF277558),
    successSoft: Color(0xFFE9F4EC),
    warning: Color(0xFF9A571F),
    warningSoft: Color(0xFFFAEBD9),
    danger: Color(0xFFAE4545),
  );

  /// Mode sombre : mêmes teintes, éclaircies pour rester lisibles sur fond foncé.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    primary: Color(0xFF7E5FEA),
    primarySoft: Color(0xFF2A2340),
    primaryMuted: Color(0xFF9479F0),
    background: Color(0xFF141219),
    surface: Color(0xFF1E1B25),
    segment: Color(0xFF28242F),
    border: Color(0xFF34303D),
    ink: Color(0xFFEDEAF3),
    muted: Color(0xFFA59EB3),
    success: Color(0xFF5CC39A),
    successSoft: Color(0xFF15302A),
    warning: Color(0xFFE6A869),
    warningSoft: Color(0xFF3A2A19),
    danger: Color(0xFFF07F7F),
  );
}

/// Couleurs de l'interface, selon le thème actif (clair ou sombre).
///
/// L'app choisit la palette au démarrage et quand l'utilisateur change de
/// thème (voir `ThemeCubit`) ; les widgets lisent toujours `AppColors.xxx`.
abstract final class AppColors {
  static AppPalette _palette = AppPalette.light;

  static AppPalette get palette => _palette;
  static bool get isDark => _palette.brightness == Brightness.dark;

  static void use(AppPalette palette) => _palette = palette;

  static Color get primary => _palette.primary;
  static Color get primarySoft => _palette.primarySoft;
  static Color get primaryMuted => _palette.primaryMuted;

  static Color get background => _palette.background;
  static Color get surface => _palette.surface;
  static Color get segment => _palette.segment;
  static Color get border => _palette.border;

  static Color get ink => _palette.ink;
  static Color get muted => _palette.muted;

  static Color get success => _palette.success;
  static Color get successSoft => _palette.successSoft;
  static Color get warning => _palette.warning;
  static Color get warningSoft => _palette.warningSoft;
  static Color get danger => _palette.danger;
}
