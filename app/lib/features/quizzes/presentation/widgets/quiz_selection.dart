import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../domain/entities/quiz.dart';
import '../bloc/quiz_list_cubit.dart';

/// Carte de quiz sélectionnable : appui long pour entrer en mode sélection,
/// puis toucher coche ou décoche. Hors sélection, le toucher ouvre le quiz.
class SelectableQuiz extends StatelessWidget {
  const SelectableQuiz({super.key, required this.quiz, required this.builder, required this.onOpen});

  final Quiz quiz;

  /// Construit la carte avec le geste à utiliser au toucher.
  final Widget Function(VoidCallback onTap) builder;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuizListCubit>();
    final (selecting, selected) = context.select(
      (QuizListCubit c) => (c.state.selecting, c.state.selectedIds.contains(quiz.id)),
    );
    return Semantics(
      selected: selecting ? selected : null,
      child: GestureDetector(
        onLongPress: selecting ? null : () => cubit.startSelection(quiz.id),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            builder(selecting ? () => cubit.toggleSelection(quiz.id) : onOpen),
            if (selecting) ...[
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: 2),
                    ),
                  ),
                ),
              ),
              // Pastille posée sur le coin : ne cache pas le texte de la carte.
              Positioned(
                top: -8,
                right: -8,
                child: IgnorePointer(
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? AppColors.primary : AppColors.surface,
                      border: Border.all(color: selected ? AppColors.primary : AppColors.muted, width: 2),
                    ),
                    child: selected ? const AppIcon(AppIcons.check, size: 15, color: Colors.white) : null,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Barre du mode sélection : nombre choisi, Tout, Annuler, Supprimer.
class QuizSelectionBar extends StatelessWidget {
  const QuizSelectionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<QuizListCubit>().state;
    final cubit = context.read<QuizListCubit>();
    final count = state.selectedIds.length;
    final all = count == state.quizzes.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 0 ? 'Touche les quiz à supprimer' : Fmt.plural(count, 'quiz sélectionné', 'quiz sélectionnés'),
              style: AppText.semibold(12, color: AppColors.primary),
            ),
          ),
          TextButton(
            onPressed: state.deleting ? null : (all ? cubit.cancelSelection : cubit.selectAll),
            child: Text(all ? 'Aucun' : 'Tout', style: AppText.semibold(12, color: AppColors.primary)),
          ),
          TextButton(
            onPressed: state.deleting ? null : cubit.cancelSelection,
            child: Text('Annuler', style: AppText.semibold(12, color: AppColors.muted)),
          ),
          FilledButton(
            onPressed: count == 0 || state.deleting ? null : () => confirmDeleteQuizzes(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: state.deleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text('Supprimer', style: AppText.semibold(12, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// Confirme la suppression des quiz sélectionnés, en annonçant les remises perdues.
Future<void> confirmDeleteQuizzes(BuildContext context) async {
  final cubit = context.read<QuizListCubit>();
  final quizzes = cubit.state.selectedQuizzes;
  if (quizzes.isEmpty) return;
  final submissions = quizzes.fold(0, (sum, q) => sum + q.submissionCount);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        quizzes.length == 1 ? 'Supprimer « ${quizzes.single.title} » ?' : 'Supprimer ${quizzes.length} quiz ?',
        style: AppText.bold(17),
      ),
      content: Text(
        [
          'Suppression définitive : les questions${submissions > 0 ? ' et ${Fmt.plural(submissions, 'remise')} d’étudiants' : ''} seront effacées.',
          if (submissions > 0) 'Les classements et les points des étudiants seront recalculés.',
        ].join('\n\n'),
        style: AppText.regular(13, color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Annuler', style: AppText.semibold(13, color: AppColors.muted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Supprimer', style: AppText.semibold(13, color: AppColors.danger)),
        ),
      ],
    ),
  );
  if (confirmed == true) await cubit.deleteSelected();
}
