import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/core/error/failure.dart';
import 'package:quiz_arena/core/error/result.dart';
import 'package:quiz_arena/features/quizzes/domain/entities/quiz.dart';
import 'package:quiz_arena/features/quizzes/domain/repositories/quiz_repository.dart';
import 'package:quiz_arena/features/quizzes/presentation/bloc/quiz_list_cubit.dart';

class MockQuizRepository extends Mock implements QuizRepository {}

Quiz quiz(String id, {int submissions = 0}) => Quiz(
  id: id,
  courseId: 'c1',
  courseName: 'Développement mobile',
  title: 'Quiz $id',
  durationMinutes: 10,
  maxAttempts: 1,
  questionCount: 5,
  status: QuizStatus.open,
  submissionCount: submissions,
);

void main() {
  late MockQuizRepository repo;
  final loaded = QuizListState(status: QuizListStatus.success, quizzes: [quiz('a'), quiz('b'), quiz('c')]);

  setUp(() => repo = MockQuizRepository());

  group('Sélection', () {
    blocTest<QuizListCubit, QuizListState>(
      'appui long : mode sélection avec le quiz coché ; toucher coche / décoche',
      build: () => QuizListCubit(repo),
      seed: () => loaded,
      act: (c) => c
        ..startSelection('a')
        ..toggleSelection('b')
        ..toggleSelection('a'),
      expect: () => [
        isA<QuizListState>().having((s) => s.selecting, 'selecting', true).having((s) => s.selectedIds, 'ids', {'a'}),
        isA<QuizListState>().having((s) => s.selectedIds, 'ids', {'a', 'b'}),
        isA<QuizListState>().having((s) => s.selectedIds, 'ids', {'b'}),
      ],
    );

    blocTest<QuizListCubit, QuizListState>(
      'Tout, puis Annuler',
      build: () => QuizListCubit(repo),
      seed: () => loaded,
      act: (c) => c
        ..startSelection()
        ..selectAll()
        ..cancelSelection(),
      skip: 1,
      expect: () => [
        isA<QuizListState>().having((s) => s.selectedIds, 'ids', {'a', 'b', 'c'}),
        isA<QuizListState>()
            .having((s) => s.selecting, 'selecting', false)
            .having((s) => s.selectedIds, 'ids', isEmpty),
      ],
    );
  });

  group('Suppression', () {
    blocTest<QuizListCubit, QuizListState>(
      'les quiz sélectionnés disparaissent de la liste, message de confirmation',
      setUp: () => when(() => repo.deleteQuiz(any())).thenAnswer((_) async => const Ok(null)),
      build: () => QuizListCubit(repo),
      seed: () => loaded.copyWith(selecting: true, selectedIds: {'a', 'c'}),
      act: (c) => c.deleteSelected(),
      expect: () => [
        isA<QuizListState>().having((s) => s.deleting, 'deleting', true),
        isA<QuizListState>()
            .having((s) => s.quizzes.map((q) => q.id), 'restants', ['b'])
            .having((s) => s.selecting, 'selecting', false)
            .having((s) => s.deleting, 'deleting', false)
            .having((s) => s.notice, 'notice', '2 quiz supprimés.'),
      ],
      verify: (_) {
        verify(() => repo.deleteQuiz('a')).called(1);
        verify(() => repo.deleteQuiz('c')).called(1);
      },
    );

    blocTest<QuizListCubit, QuizListState>(
      'échec partiel : le quiz non supprimé reste affiché et sélectionné',
      setUp: () {
        when(() => repo.deleteQuiz('a')).thenAnswer((_) async => const Ok(null));
        when(() => repo.deleteQuiz('b')).thenAnswer((_) async => const Err(NetworkFailure()));
      },
      build: () => QuizListCubit(repo),
      seed: () => loaded.copyWith(selecting: true, selectedIds: {'a', 'b'}),
      act: (c) => c.deleteSelected(),
      skip: 1,
      expect: () => [
        isA<QuizListState>()
            .having((s) => s.quizzes.map((q) => q.id), 'restants', ['b', 'c'])
            .having((s) => s.selectedIds, 'ids', {'b'})
            .having((s) => s.notice, 'notice', allOf(contains('1 quiz supprimé'), contains('Échec'))),
      ],
    );

    blocTest<QuizListCubit, QuizListState>(
      'rien de sélectionné : aucun appel réseau',
      build: () => QuizListCubit(repo),
      seed: () => loaded.copyWith(selecting: true),
      act: (c) => c.deleteSelected(),
      expect: () => <QuizListState>[],
      verify: (_) => verifyNever(() => repo.deleteQuiz(any())),
    );
  });
}
