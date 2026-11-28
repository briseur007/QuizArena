import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

enum QuizListStatus { initial, loading, success, failure }

final class QuizListState extends Equatable {
  const QuizListState({
    this.status = QuizListStatus.initial,
    this.quizzes = const [],
    this.message,
    this.selecting = false,
    this.selectedIds = const {},
    this.deleting = false,
    this.notice,
  });

  final QuizListStatus status;
  final List<Quiz> quizzes;
  final String? message;

  /// Enseignant : mode sélection (pour supprimer plusieurs quiz).
  final bool selecting;
  final Set<String> selectedIds;
  final bool deleting;

  /// Message ponctuel (SnackBar) après une suppression.
  final String? notice;

  bool get isEmpty => status == QuizListStatus.success && quizzes.isEmpty;

  List<Quiz> get selectedQuizzes => quizzes.where((q) => selectedIds.contains(q.id)).toList();

  QuizListState copyWith({
    List<Quiz>? quizzes,
    bool? selecting,
    Set<String>? selectedIds,
    bool? deleting,
    String? notice,
  }) => QuizListState(
    status: status,
    quizzes: quizzes ?? this.quizzes,
    message: message,
    selecting: selecting ?? this.selecting,
    selectedIds: selectedIds ?? this.selectedIds,
    deleting: deleting ?? this.deleting,
    notice: notice,
  );

  @override
  List<Object?> get props => [status, quizzes, message, selecting, selectedIds, deleting, notice];
}

/// Liste de quiz réutilisée par plusieurs écrans : quiz d'un cours,
/// « à faire » de l'étudiant, quiz publiés de l'enseignant.
class QuizListCubit extends Cubit<QuizListState> {
  QuizListCubit(this._repository) : super(const QuizListState());

  final QuizRepository _repository;
  Future<Result<List<Quiz>>> Function()? _lastQuery;

  Future<void> loadCourse(String courseId) => _load(() => _repository.courseQuizzes(courseId));

  Future<void> loadTodo() => _load(() => _repository.myQuizzes(todo: true));

  /// Enseignant : quiz publiés (ouverts puis fermés) pour l'onglet Résultats.
  Future<void> loadPublished() => _load(() async {
    final open = await _repository.myQuizzes(status: QuizStatus.open);
    final closed = await _repository.myQuizzes(status: QuizStatus.closed);
    return switch ((open, closed)) {
      (Ok(value: final a), Ok(value: final b)) => Ok([...a, ...b]),
      (Err(:final failure), _) || (_, Err(:final failure)) => Err(failure),
    };
  });

  // --- Sélection et suppression (enseignant) ---

  void startSelection([String? quizId]) =>
      emit(state.copyWith(selecting: true, selectedIds: {...state.selectedIds, ?quizId}));

  void toggleSelection(String quizId) {
    final ids = {...state.selectedIds};
    if (!ids.remove(quizId)) ids.add(quizId);
    emit(state.copyWith(selectedIds: ids));
  }

  void selectAll() => emit(state.copyWith(selectedIds: {for (final q in state.quizzes) q.id}));

  void cancelSelection() => emit(state.copyWith(selecting: false, selectedIds: const {}));

  /// Supprime les quiz sélectionnés ; ceux qui échouent restent sélectionnés.
  Future<void> deleteSelected() async {
    final ids = state.selectedIds.toList();
    if (ids.isEmpty || state.deleting) return;
    emit(state.copyWith(deleting: true));

    final results = await Future.wait(ids.map(_repository.deleteQuiz));
    if (isClosed) return;
    final deleted = {
      for (final (i, result) in results.indexed)
        if (result is Ok) ids[i],
    };
    final failure = results.whereType<Err<void>>().firstOrNull?.failure;
    final remaining = {...ids.where((id) => !deleted.contains(id))};
    final done = deleted.length == 1 ? '1 quiz supprimé.' : '${deleted.length} quiz supprimés.';

    emit(
      state.copyWith(
        quizzes: state.quizzes.where((q) => !deleted.contains(q.id)).toList(),
        selecting: remaining.isNotEmpty,
        selectedIds: remaining,
        deleting: false,
        notice: failure == null ? done : '${deleted.isEmpty ? '' : '$done '}Échec : ${failure.message}',
      ),
    );
  }

  Future<void> retry() async {
    final query = _lastQuery;
    if (query != null) await _load(query);
  }

  Future<void> _load(Future<Result<List<Quiz>>> Function() query) async {
    _lastQuery = query;
    emit(QuizListState(status: QuizListStatus.loading, quizzes: state.quizzes));
    final result = await query();
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => QuizListState(status: QuizListStatus.success, quizzes: value),
      Err(:final failure) => QuizListState(status: QuizListStatus.failure, message: failure.message),
    });
  }
}
