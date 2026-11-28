import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/core/error/failure.dart';
import 'package:quiz_arena/core/error/result.dart';
import 'package:quiz_arena/features/courses/domain/repositories/course_repository.dart';
import 'package:quiz_arena/features/courses/presentation/bloc/join_course_cubit.dart';
import 'package:quiz_arena/features/courses/presentation/invite/invite_link.dart';

import '../../helpers/fixtures.dart';

class MockCourseRepository extends Mock implements CourseRepository {}

void main() {
  late MockCourseRepository repo;

  setUp(() => repo = MockCourseRepository());

  group('JoinCourseCubit (lien d’invitation)', () {
    blocTest<JoinCourseCubit, JoinCourseState>(
      'étudiant : inscription puis ouverture du cours',
      setUp: () => when(() => repo.joinCourse('MOBL3A')).thenAnswer((_) async => const Ok(Fx.mobile)),
      build: () => JoinCourseCubit(repo),
      act: (c) => c.join('MOBL3A', isTeacher: false),
      expect: () => [const JoinInProgress(), const JoinSucceeded(courseId: 'c1', course: Fx.mobile)],
    );

    blocTest<JoinCourseCubit, JoinCourseState>(
      'déjà inscrit : on ouvre quand même le cours (identifiant renvoyé par le serveur)',
      setUp: () {
        when(() => repo.joinCourse('MOBL3A')).thenAnswer(
          (_) async =>
              const Err(ConflictFailure('Déjà inscrit', code: 'ALREADY_ENROLLED', details: {'courseId': 'c1'})),
        );
        when(() => repo.fetchCourses()).thenAnswer((_) async => const Ok([Fx.databases, Fx.mobile]));
      },
      build: () => JoinCourseCubit(repo),
      act: (c) => c.join('MOBL3A', isTeacher: false),
      expect: () => [
        const JoinInProgress(),
        const JoinSucceeded(courseId: 'c1', course: Fx.mobile, alreadyMember: true),
      ],
    );

    blocTest<JoinCourseCubit, JoinCourseState>(
      'code changé par l’enseignant : lien invalide, pas de « Réessayer »',
      setUp: () => when(() => repo.joinCourse('OLD123')).thenAnswer((_) async => const Err(NotFoundFailure())),
      build: () => JoinCourseCubit(repo),
      act: (c) => c.join('OLD123', isTeacher: false),
      expect: () => [
        const JoinInProgress(),
        isA<JoinFailed>()
            .having((s) => s.message, 'message', contains('plus valide'))
            .having((s) => s.canRetry, 'canRetry', isFalse),
      ],
    );

    blocTest<JoinCourseCubit, JoinCourseState>(
      'réseau coupé : erreur avec « Réessayer »',
      setUp: () => when(() => repo.joinCourse('MOBL3A')).thenAnswer((_) async => const Err(NetworkFailure())),
      build: () => JoinCourseCubit(repo),
      act: (c) => c.join('MOBL3A', isTeacher: false),
      expect: () => [const JoinInProgress(), const JoinFailed('Connexion impossible. Vérifie ton réseau.')],
    );

    blocTest<JoinCourseCubit, JoinCourseState>(
      'enseignant : le lien est réservé aux étudiants, aucun appel réseau',
      build: () => JoinCourseCubit(repo),
      act: (c) => c.join('MOBL3A', isTeacher: true),
      expect: () => [const JoinNotStudent()],
      verify: (_) => verifyNever(() => repo.joinCourse(any())),
    );
  });

  group('InviteLink', () {
    test('web : lien vers l’app elle-même', () {
      expect(
        InviteLink.forCode('MOBL3A', webBase: Uri.parse('http://localhost:5050/#/home')),
        'http://localhost:5050/#/join/MOBL3A',
      );
    });

    test('message à partager : lien et code', () {
      final text = InviteLink.message(
        courseName: 'Développement mobile',
        code: 'MOBL3A',
        webBase: Uri.parse('http://localhost:5050/'),
      );
      expect(text, contains('http://localhost:5050/#/join/MOBL3A'));
      expect(text, contains('code MOBL3A'));
      expect(text, contains('Développement mobile'));
    });
  });
}
