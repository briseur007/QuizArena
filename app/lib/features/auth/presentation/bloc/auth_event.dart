part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Au démarrage : y a-t-il une session valide ?
final class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Envoyé par les formulaires de connexion / d'inscription.
final class AuthLoggedIn extends AuthEvent {
  const AuthLoggedIn(this.user);
  final User user;

  @override
  List<Object?> get props => [user];
}

/// Le profil a été modifié : on met à jour l'utilisateur de la session.
final class AuthUserUpdated extends AuthEvent {
  const AuthUserUpdated(this.user);
  final User user;

  @override
  List<Object?> get props => [user];
}

/// Recharge le profil (niveau et points) depuis le serveur, ex. après un quiz.
final class AuthProfileRefreshRequested extends AuthEvent {
  const AuthProfileRefreshRequested();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
