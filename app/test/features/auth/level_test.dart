import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_arena/core/error/failure.dart';
import 'package:quiz_arena/core/error/result.dart';
import 'package:quiz_arena/features/auth/data/models/user_model.dart';
import 'package:quiz_arena/features/auth/domain/entities/user.dart';
import 'package:quiz_arena/features/auth/domain/repositories/auth_repository.dart';
import 'package:quiz_arena/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:quiz_arena/features/auth/presentation/pages/profile_page.dart';

import '../../helpers/fixtures.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const levelThree = User(
  id: 'u1',
  name: 'Amina Ouédraogo',
  email: 'amina@universite.bf',
  role: UserRole.student,
  level: 3,
  points: 62,
  levelPoints: 50,
  nextLevelPoints: 90,
);

void main() {
  group('Progression (User)', () {
    test('avancement vers le niveau suivant et points restants', () {
      expect(levelThree.levelProgress, closeTo(12 / 40, 1e-9));
      expect(levelThree.pointsToNextLevel, 28);
    });

    test('JSON du serveur', () {
      final user = UserModel.fromJson({
        'id': 'u1',
        'name': 'Amina Ouédraogo',
        'email': 'amina@universite.bf',
        'role': 'student',
        'level': 3,
        'points': 62,
        'levelPoints': 50,
        'nextLevelPoints': 90,
      });
      expect(user, levelThree);
      expect(UserModel.fromJson(UserModel.toJson(user)), levelThree); // cache hors ligne
    });
  });

  group('Actualisation du profil après un quiz', () {
    late MockAuthRepository repo;
    late StreamController<void> expired;

    setUp(() {
      repo = MockAuthRepository();
      expired = StreamController<void>.broadcast();
      when(() => repo.sessionExpired).thenAnswer((_) => expired.stream);
    });
    tearDown(() => expired.close());

    blocTest<AuthBloc, AuthState>(
      'nouveau niveau renvoyé par le serveur',
      setUp: () => when(() => repo.currentUser()).thenAnswer((_) async => const Ok(levelThree)),
      build: () => AuthBloc(repo),
      seed: () => const AuthState.authenticated(Fx.student),
      act: (b) => b.add(const AuthProfileRefreshRequested()),
      expect: () => [const AuthState.authenticated(levelThree)],
    );

    blocTest<AuthBloc, AuthState>(
      'échec réseau : on garde le profil affiché',
      setUp: () => when(() => repo.currentUser()).thenAnswer((_) async => const Err(NetworkFailure())),
      build: () => AuthBloc(repo),
      seed: () => const AuthState.authenticated(Fx.student),
      act: (b) => b.add(const AuthProfileRefreshRequested()),
      expect: () => <AuthState>[],
    );

    blocTest<AuthBloc, AuthState>(
      'non connecté : rien à actualiser',
      build: () => AuthBloc(repo),
      seed: () => const AuthState.unauthenticated(),
      act: (b) => b.add(const AuthProfileRefreshRequested()),
      expect: () => <AuthState>[],
      verify: (_) => verifyNever(() => repo.currentUser()),
    );
  });

  testWidgets('carte de niveau du profil', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LevelCard(user: levelThree)),
      ),
    );
    expect(find.text('Niveau 3'), findsOneWidget);
    expect(find.text('62 points'), findsOneWidget);
    expect(find.text('Encore 28 points pour le niveau 4'), findsOneWidget);
  });
}
