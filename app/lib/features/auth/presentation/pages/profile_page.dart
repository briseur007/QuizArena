import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/progress_track.dart';
import '../../../../core/widgets/segmented_switch.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/tag.dart';
import '../../domain/entities/user.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/logout_button.dart';

/// Onglet Profil (pas de maquette dédiée).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      body: ScreenBody(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MON PROFIL', style: AppText.bold(10, color: AppColors.primary)),
              const SizedBox(height: 2),
              Text(user.name, style: AppText.bold(25)),
            ],
          ),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row('Adresse e-mail', Text(user.email, style: AppText.semibold(13))),
                Divider(height: 24, color: AppColors.border),
                _row('Rôle', Tag(user.role.label)),
              ],
            ),
          ),
          if (!user.isTeacher) LevelCard(user: user),
          const AppearanceCard(),
          SurfaceCard(
            onTap: () => context.push(Routes.editProfile),
            child: Row(
              children: [
                AppIcon(AppIcons.user, size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(child: Text('Modifier mes informations', style: AppText.semibold(14))),
                AppIcon(AppIcons.chevron, color: AppColors.muted),
              ],
            ),
          ),
          PrimaryButton(label: 'Se déconnecter', trailingIcon: null, onPressed: () => confirmLogout(context)),
          Text(
            'Serveur : ${AppConfig.apiUrl}',
            style: AppText.regular(10, color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  static Widget _row(String label, Widget value) => Row(
    children: [
      Expanded(
        child: Text(label, style: AppText.regular(12, color: AppColors.muted)),
      ),
      value,
    ],
  );
}

/// Niveau et points de l'étudiant, avec l'avancement vers le niveau suivant.
class LevelCard extends StatelessWidget {
  const LevelCard({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Niveau ${user.level}', style: AppText.bold(20))),
              Tag(Fmt.plural(user.points, 'point')),
            ],
          ),
          const SizedBox(height: 12),
          ProgressTrack(value: user.levelProgress, height: 8),
          const SizedBox(height: 8),
          Text(
            'Encore ${Fmt.plural(user.pointsToNextLevel, 'point')} pour le niveau ${user.level + 1}',
            style: AppText.medium(12, color: AppColors.primary),
          ),
          const SizedBox(height: 10),
          Text(
            '1 point par bonne réponse. Pour chaque quiz, seule ta meilleure tentative compte. '
            'Chaque niveau demande un peu plus de points que le précédent.',
            style: AppText.regular(11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Thème de l'app : clair (jour), sombre (nuit) ou celui du téléphone.
class AppearanceCard extends StatelessWidget {
  const AppearanceCard({super.key});

  static const _labels = {ThemeMode.light: 'Clair', ThemeMode.dark: 'Sombre', ThemeMode.system: 'Auto'};

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeCubit>().state;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Apparence', style: AppText.bold(15)),
          const SizedBox(height: 4),
          Text(
            mode == ThemeMode.system
                ? 'Suit le thème du téléphone (jour ou nuit).'
                : mode == ThemeMode.dark
                ? 'Thème sombre, plus reposant le soir.'
                : 'Thème clair, celui de la maquette.',
            style: AppText.regular(11, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          SegmentedSwitch<ThemeMode>(options: _labels, selected: mode, onChanged: context.read<ThemeCubit>().select),
        ],
      ),
    );
  }
}
