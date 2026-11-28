import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/primary_button.dart';

import '../bloc/courses_bloc.dart';
import '../invite/invite_link.dart';

/// « Inviter des étudiants » : code du cours, lien à partager, nouveau code.
Future<void> showInviteSheet(BuildContext context, String courseId) {
  final bloc = context.read<CoursesBloc>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _InviteSheet(courseId: courseId),
    ),
  );
}

class _InviteSheet extends StatelessWidget {
  const _InviteSheet({required this.courseId});

  final String courseId;

  Future<void> _copy(BuildContext context, String text, String confirmation) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(confirmation)));
    }
  }

  Future<void> _regenerate(BuildContext context) async {
    final bloc = context.read<CoursesBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Générer un nouveau code ?', style: AppText.bold(17)),
        content: Text(
          'L’ancien code et l’ancien lien ne fonctionneront plus. '
          'Les étudiants déjà inscrits restent inscrits.',
          style: AppText.regular(13, color: AppColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annuler', style: AppText.semibold(13, color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Nouveau code', style: AppText.semibold(13, color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) bloc.add(CourseCodeRegenerateRequested(courseId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoursesBloc, CoursesState>(
      builder: (context, state) {
        final course = state.courses.where((c) => c.id == courseId).firstOrNull;
        final code = course?.code;
        if (course == null || code == null) return const SizedBox(height: 120);
        final busy = state.action == ActionStatus.inProgress;
        final link = InviteLink.forCode(code);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Inviter des étudiants', style: AppText.bold(19)),
                const SizedBox(height: 2),
                Text(course.name, style: AppText.medium(12, color: AppColors.muted)),
                const SizedBox(height: 16),

                // Code : à écrire au tableau ou à dicter.
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      Text('CODE DU COURS', style: AppText.bold(10, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(code, style: AppText.bold(32, color: Colors.white).copyWith(letterSpacing: 6)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Lien : un clic suffit à l'étudiant (connexion, puis inscription).
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
                  child: Text(link, style: AppText.medium(12, color: AppColors.primary)),
                ),
                const SizedBox(height: 6),
                Text(
                  'L’étudiant clique sur le lien, se connecte (ou crée son compte) '
                  'et rejoint le cours automatiquement.',
                  style: AppText.regular(11, color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                // Partage natif (WhatsApp, SMS…) sur téléphone ; sur le web, on copie.
                if (!kIsWeb) ...[
                  PrimaryButton(
                    label: 'Partager le lien',
                    trailingIcon: null,
                    onPressed: busy
                        ? null
                        : () => SharePlus.instance.share(
                            ShareParams(
                              text: InviteLink.message(courseName: course.name, code: code),
                              subject: 'Invitation au cours ${course.name}',
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _OutlineAction(
                        label: 'Copier le lien',
                        onPressed: busy
                            ? null
                            // Le lien seul, prêt à coller où l'enseignant veut.
                            : () => _copy(context, link, 'Lien d’invitation copié.'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OutlineAction(
                        label: 'Copier le code',
                        onPressed: busy ? null : () => _copy(context, code, 'Code $code copié.'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: busy ? null : () => _regenerate(context),
                  icon: const AppIcon(AppIcons.close, size: 15, color: AppColors.danger),
                  label: Text(
                    busy ? 'Génération…' : 'Le code a circulé ? Générer un nouveau code',
                    style: AppText.semibold(12, color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 13),
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label, style: AppText.semibold(13, color: AppColors.primary)),
    );
  }
}
