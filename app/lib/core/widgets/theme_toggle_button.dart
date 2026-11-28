import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/theme_cubit.dart';
import 'app_icon.dart';

/// Bouton soleil / lune : bascule entre le thème clair (jour) et sombre (nuit).
/// Le profil propose aussi « Auto » (thème du téléphone).
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeCubit>(); // reconstruit l'icône au changement
    final dark = AppColors.isDark;
    return IconButton(
      tooltip: dark ? 'Passer en mode jour' : 'Passer en mode nuit',
      onPressed: () => context.read<ThemeCubit>().select(dark ? ThemeMode.light : ThemeMode.dark),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: AppColors.border),
        ),
      ),
      icon: AppIcon(dark ? AppIcons.sun : AppIcons.moon, size: 18, color: AppColors.primary),
    );
  }
}
