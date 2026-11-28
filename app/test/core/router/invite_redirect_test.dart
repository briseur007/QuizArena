import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/router/app_router.dart';
import 'package:quiz_arena/core/router/pending_invite.dart';
import 'package:quiz_arena/core/router/routes.dart';
import 'package:quiz_arena/features/auth/presentation/bloc/auth_bloc.dart';

import '../../helpers/fixtures.dart';

void main() {
  late PendingInvite invite;

  setUp(() => invite = PendingInvite());

  group('Routes.joinCodeOf', () {
    test('extrait le code (en majuscules)', () {
      expect(Routes.joinCodeOf('/join/mobl3a'), 'MOBL3A');
      expect(Routes.joinCodeOf('/join/AB'), isNull); // trop court
      expect(Routes.joinCodeOf('/home'), isNull);
    });
  });

  group('Lien d’invitation et connexion', () {
    test('non connecté : le code est retenu et on passe par la connexion', () {
      final redirect = appRedirect(const AuthState.unauthenticated(), '/join/MOBL3A', invite);
      expect(redirect, Routes.login);
      expect(invite.value, 'MOBL3A');
    });

    test('démarrage de l’app sur le lien (session inconnue) : code retenu', () {
      expect(appRedirect(const AuthState.unknown(), '/join/MOBL3A', invite), Routes.splash);
      expect(invite.value, 'MOBL3A');
    });

    test('une fois connecté, retour au lien (une seule fois)', () {
      invite.value = 'MOBL3A';
      expect(appRedirect(const AuthState.authenticated(Fx.student), Routes.login, invite), '/join/MOBL3A');
      expect(invite.value, isNull);
      // Le lien est consommé : la connexion suivante mène à l'accueil.
      expect(appRedirect(const AuthState.authenticated(Fx.student), Routes.login, invite), Routes.home);
    });

    test('après une inscription aussi', () {
      invite.value = 'MOBL3A';
      expect(appRedirect(const AuthState.authenticated(Fx.student), Routes.register, invite), '/join/MOBL3A');
    });

    test('déjà connecté : le lien s’ouvre directement', () {
      expect(appRedirect(const AuthState.authenticated(Fx.student), '/join/MOBL3A', invite), isNull);
    });

    test('sans lien : comportement inchangé', () {
      expect(appRedirect(const AuthState.unauthenticated(), '/home', invite), Routes.login);
      expect(appRedirect(const AuthState.authenticated(Fx.student), Routes.login, invite), Routes.home);
      expect(invite.value, isNull);
    });
  });
}
