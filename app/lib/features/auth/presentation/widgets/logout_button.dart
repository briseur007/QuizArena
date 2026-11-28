import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_icon.dart';
import '../bloc/auth_bloc.dart';

/// Demande confirmation, puis déconnecte (la garde du routeur renvoie vers
/// l'écran de connexion).
Future<void> confirmLogout(BuildContext context) async {
  final bloc = context.read<AuthBloc>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text('Se déconnecter ?', style: AppText.bold(17)),
      content: Text(
        'Tu pourras te reconnecter avec ton e-mail et ton mot de passe.',
        style: AppText.regular(13, color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Annuler', style: AppText.semibold(13, color: AppColors.muted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Se déconnecter', style: AppText.semibold(13, color: AppColors.danger)),
        ),
      ],
    ),
  );
  if (confirmed == true) bloc.add(const AuthLogoutRequested());
}

/// Bouton « Se déconnecter » en haut des écrans d'accueil.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Se déconnecter',
      onPressed: () => confirmLogout(context),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      icon: const AppIcon(AppIcons.logout, size: 18, color: AppColors.primary),
    );
  }
}
