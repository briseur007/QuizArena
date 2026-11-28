import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/core/error/result.dart';
import 'package:quiz_arena/features/quizzes/data/models/quiz_models.dart';
import 'package:quiz_arena/features/quizzes/domain/entities/quiz.dart';
import 'package:quiz_arena/features/quizzes/domain/entities/quiz_draft.dart';
import 'package:quiz_arena/features/quizzes/domain/repositories/quiz_repository.dart';
import 'package:quiz_arena/features/quizzes/presentation/bloc/quiz_editor_bloc.dart';

import '../../helpers/fixtures.dart';

class MockQuizRepository extends Mock implements QuizRepository {}

Quiz quizWith({DateTime? opensAt, DateTime? closesAt, QuizStatus status = QuizStatus.open}) => Quiz(
  id: 'q1',
  courseId: 'c1',
  courseName: 'Développement mobile',
  title: 'Flutter & BLoC',
  durationMinutes: 10,
  maxAttempts: 1,
  questionCount: 3,
  status: status,
  opensAt: opensAt,
  closesAt: closesAt,
);

void main() {
  final now = DateTime.now();

  group('Quiz.isUpcoming / canAttempt', () {
    test('ouverture future : à venir, pas encore jouable', () {
      final quiz = quizWith(opensAt: now.add(const Duration(hours: 1)));
      expect(quiz.isUpcoming(), isTrue);
      expect(quiz.canAttempt, isFalse);
    });

    test('ouverture passée : jouable', () {
      final quiz = quizWith(opensAt: now.subtract(const Duration(minutes: 1)));
      expect(quiz.isUpcoming(), isFalse);
      expect(quiz.canAttempt, isTrue);
    });

    test('sans horaires : jouable comme avant', () => expect(quizWith().canAttempt, isTrue));
  });

  group('JSON des horaires', () {
    test('le serveur envoie de l’UTC ; l’app affiche l’heure locale', () {
      final quiz = QuizModel.fromJson({
        'id': 'q1',
        'courseId': 'c1',
        'title': 'Quiz',
        'status': 'open',
        'opensAt': '2026-12-01T10:00:00.000Z',
        'closesAt': null,
      });
      expect(quiz.opensAt, DateTime.utc(2026, 12, 1, 10).toLocal());
      expect(quiz.opensAt!.isUtc, isFalse);
      expect(quiz.closesAt, isNull);
    });

    test('l’app envoie de l’UTC ; null retire l’horaire', () {
      final local = DateTime(2026, 12, 1, 10);
      final json = QuizDraftModel.toJson(QuizDraft(courseId: 'c1', title: 'Quiz', opensAt: local));
      expect(json['opensAt'], local.toUtc().toIso8601String());
      expect(json.containsKey('closesAt'), isTrue);
      expect(json['closesAt'], isNull);
    });
  });

  group('Éditeur : horaires', () {
    late MockQuizRepository repo;

    setUpAll(() => registerFallbackValue(const QuizDraft(courseId: 'c1')));
    setUp(() => repo = MockQuizRepository());

    final opens = DateTime(2030, 1, 6, 10);
    final closes = DateTime(2030, 1, 6, 10, 30);
    final ready = QuizEditorState(
      status: EditorStatus.ready,
      draft: QuizDraft(courseId: 'c1', title: 'Flutter & BLoC', questions: const [Fx.completeQuestion]),
    );

    blocTest<QuizEditorBloc, QuizEditorState>(
      'choisir puis retirer les horaires',
      build: () => QuizEditorBloc(repo),
      seed: () => ready,
      act: (b) => b
        ..add(EditorOpensAtChanged(opens))
        ..add(EditorClosesAtChanged(closes))
        ..add(const EditorOpensAtChanged(null)),
      expect: () => [
        isA<QuizEditorState>().having((s) => s.draft.opensAt, 'opensAt', opens).having((s) => s.dirty, 'dirty', true),
        isA<QuizEditorState>().having((s) => s.draft.closesAt, 'closesAt', closes),
        isA<QuizEditorState>()
            .having((s) => s.draft.opensAt, 'opensAt', isNull)
            .having((s) => s.draft.closesAt, 'closesAt', closes),
      ],
    );

    test('fermeture avant l’ouverture : refusée localement', () {
      final draft = ready.draft.withSchedule(opensAt: closes, closesAt: opens);
      expect(QuizEditorBloc.validate(draft, forPublish: false)?.message, contains('après l’heure d’ouverture'));
    });

    test('publication avec une fermeture déjà passée : refusée localement', () {
      final draft = ready.draft.withSchedule(opensAt: null, closesAt: DateTime(2020));
      expect(QuizEditorBloc.validate(draft, forPublish: false), isNull); // un brouillon peut l'avoir
      expect(QuizEditorBloc.validate(draft, forPublish: true)?.message, contains('déjà passée'));
    });

    blocTest<QuizEditorBloc, QuizEditorState>(
      'publication programmée : message avec l’heure d’ouverture',
      setUp: () {
        when(() => repo.saveDraft(any())).thenAnswer((i) async {
          final d = i.positionalArguments.first as QuizDraft;
          return Ok(d.copyWith(id: 'q1'));
        });
        when(() => repo.publish('q1')).thenAnswer((_) async => Ok(quizWith()));
      },
      build: () => QuizEditorBloc(repo),
      seed: () => ready.copyWith(
        draft: ready.draft.withSchedule(opensAt: opens, closesAt: closes),
      ),
      act: (b) => b.add(const EditorPublishRequested()),
      skip: 3,
      expect: () => [
        isA<QuizEditorState>()
            .having((s) => s.status, 'status', EditorStatus.published)
            .having((s) => s.message, 'message', startsWith('Quiz programmé')),
      ],
    );
  });
}
