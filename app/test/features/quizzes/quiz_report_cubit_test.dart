import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/core/error/failure.dart';
import 'package:quiz_arena/core/error/result.dart';
import 'package:quiz_arena/core/live/live_updates.dart';
import 'package:quiz_arena/features/quizzes/domain/entities/quiz.dart';
import 'package:quiz_arena/features/quizzes/domain/entities/quiz_report.dart';
import 'package:quiz_arena/features/quizzes/domain/repositories/quiz_repository.dart';
import 'package:quiz_arena/features/quizzes/presentation/bloc/quiz_report_cubit.dart';

import '../../helpers/fake_live_updates.dart';

class MockQuizRepository extends Mock implements QuizRepository {}

QuizReport _report(int submitted) => QuizReport(
  quizId: 'q1',
  title: 'Flutter & BLoC',
  courseName: 'Développement mobile',
  status: QuizStatus.open,
  questionCount: 3,
  studentCount: 5,
  average: 2,
  questions: const [],
  submissions: [
    for (var i = 0; i < submitted; i++)
      Submission(attemptId: 'a$i', studentName: 'Étudiant $i', score: 2, total: 3, durationSeconds: 60),
  ],
);

/// Laisse passer les événements et les appels asynchrones en attente.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late MockQuizRepository repo;
  late FakeLiveUpdates live;

  setUp(() {
    repo = MockQuizRepository();
    live = FakeLiveUpdates();
  });

  group('QuizReportCubit (temps réel)', () {
    blocTest<QuizReportCubit, QuizReportState>(
      'charge le rapport puis s’abonne au flux du quiz',
      setUp: () => when(() => repo.report('q1')).thenAnswer((_) async => Ok(_report(1))),
      build: () => QuizReportCubit(repo, live),
      act: (c) => c.load('q1'),
      expect: () => [const QuizReportState(), QuizReportState(status: ReportStatus.success, report: _report(1))],
      verify: (_) => expect(live.watched, ['q1']),
    );

    blocTest<QuizReportCubit, QuizReportState>(
      'connexion établie : pastille « en direct », sans rechargement inutile',
      setUp: () => when(() => repo.report('q1')).thenAnswer((_) async => Ok(_report(1))),
      build: () => QuizReportCubit(repo, live),
      act: (c) async {
        await c.load('q1');
        live.emit(LiveEventType.ready);
        await _settle();
      },
      skip: 2,
      expect: () => [QuizReportState(status: ReportStatus.success, report: _report(1), live: true)],
      verify: (_) => verify(() => repo.report('q1')).called(1),
    );

    blocTest<QuizReportCubit, QuizReportState>(
      'une copie remise sur un autre téléphone : le rapport se recharge sans écran de chargement',
      setUp: () {
        var calls = 0;
        when(() => repo.report('q1')).thenAnswer((_) async => Ok(_report(++calls)));
      },
      build: () => QuizReportCubit(repo, live),
      act: (c) async {
        await c.load('q1');
        live.emit(LiveEventType.ready);
        await _settle();
        live.emit(LiveEventType.attemptSubmitted);
        await _settle();
      },
      skip: 3,
      expect: () => [QuizReportState(status: ReportStatus.success, report: _report(2), live: true)],
    );

    blocTest<QuizReportCubit, QuizReportState>(
      'coupure puis reconnexion : la pastille s’éteint, puis on recharge ce qui a été manqué',
      setUp: () {
        var calls = 0;
        when(() => repo.report('q1')).thenAnswer((_) async => Ok(_report(++calls)));
      },
      build: () => QuizReportCubit(repo, live),
      act: (c) async {
        await c.load('q1');
        live.emit(LiveEventType.ready);
        await _settle();
        live.emit(LiveEventType.disconnected);
        await _settle();
        live.emit(LiveEventType.ready);
        await _settle();
      },
      skip: 3,
      expect: () => [
        QuizReportState(status: ReportStatus.success, report: _report(1)),
        QuizReportState(status: ReportStatus.success, report: _report(1), live: true),
        QuizReportState(status: ReportStatus.success, report: _report(2), live: true),
      ],
    );

    blocTest<QuizReportCubit, QuizReportState>(
      'rechargement en échec : on garde le rapport affiché',
      setUp: () {
        var calls = 0;
        when(() => repo.report('q1'))
            .thenAnswer((_) async => ++calls == 1 ? Ok(_report(1)) : const Err(NetworkFailure('Hors ligne')));
      },
      build: () => QuizReportCubit(repo, live),
      act: (c) async {
        await c.load('q1');
        live.emit(LiveEventType.attemptSubmitted);
        await _settle();
      },
      skip: 1,
      expect: () => [QuizReportState(status: ReportStatus.success, report: _report(1))],
    );

    test('se désabonne à la fermeture de l’écran', () async {
      when(() => repo.report('q1')).thenAnswer((_) async => Ok(_report(1)));
      final cubit = QuizReportCubit(repo, live);
      await cubit.load('q1');
      expect(live.hasListener, isTrue);
      await cubit.close();
      expect(live.hasListener, isFalse);
    });
  });
}
