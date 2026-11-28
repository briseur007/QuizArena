import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/join_course_cubit.dart';

/// Lien d'invitation `/join/<code>` : inscrit l'étudiant puis ouvre le cours.
/// (La garde du routeur a déjà fait passer par la connexion si besoin.)
class JoinCoursePage extends StatelessWidget {
  const JoinCoursePage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.read<AuthBloc>().state.user?.isTeacher ?? false;
    return BlocProvider(
      create: (_) => getIt<JoinCourseCubit>()..join(code, isTeacher: isTeacher),
      child: JoinCourseView(code: code, isTeacher: isTeacher),
    );
  }
}

class JoinCourseView extends StatelessWidget {
  const JoinCourseView({super.key, required this.code, required this.isTeacher});

  final String code;
  final bool isTeacher;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JoinCourseCubit, JoinCourseState>(
      listenWhen: (_, curr) => curr is JoinSucceeded,
      listener: (context, state) {
        final joined = state as JoinSucceeded;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(joined.message)));
        // Accueil d'abord : le bouton retour de la page du cours y ramène.
        context.go(Routes.home);
        context.push(Routes.course(joined.courseId), extra: joined.course);
      },
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: switch (state) {
              JoinInProgress() || JoinSucceeded() => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const LoadingView(),
                  const SizedBox(height: 12),
                  Text('Inscription au cours $code…', style: AppText.medium(13, color: AppColors.muted)),
                ],
              ),
              JoinNotStudent() => _Message(
                title: 'Lien réservé aux étudiants',
                message:
                    'Ce lien permet aux étudiants de rejoindre le cours $code. '
                    'Partage-le à ta classe depuis la carte du cours.',
                action: 'Retour à l’accueil',
                onAction: () => context.go(Routes.home),
              ),
              JoinFailed(:final message, :final canRetry) => _Message(
                title: 'Impossible de rejoindre le cours',
                message: message,
                action: canRetry ? 'Réessayer' : 'Retour à l’accueil',
                onAction: canRetry
                    ? () => context.read<JoinCourseCubit>().join(code, isTeacher: isTeacher)
                    : () => context.go(Routes.home),
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.message, required this.action, required this.onAction});

  final String title;
  final String message;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppText.bold(22), textAlign: TextAlign.center),
        const SizedBox(height: 10),
        Text(
          message,
          style: AppText.regular(14, color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        PrimaryButton(label: action, trailingIcon: null, onPressed: onAction),
      ],
    );
  }
}
