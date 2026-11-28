import 'package:equatable/equatable.dart';

enum UserRole {
  student('Étudiant'),
  teacher('Enseignant');

  const UserRole(this.label);
  final String label;
}

class User extends Equatable {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.level = 1,
    this.points = 0,
    this.levelPoints = 0,
    this.nextLevelPoints = 20,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  /// Progression calculée par le serveur : 1 point par bonne réponse (meilleure
  /// tentative de chaque quiz) ; chaque niveau demande 10 points de plus.
  final int level;
  final int points;

  /// Points du début du niveau actuel et du niveau suivant.
  final int levelPoints;
  final int nextLevelPoints;

  /// Avancement vers le niveau suivant, entre 0 et 1.
  double get levelProgress {
    final span = nextLevelPoints - levelPoints;
    return span <= 0 ? 1 : ((points - levelPoints) / span).clamp(0, 1).toDouble();
  }

  int get pointsToNextLevel => (nextLevelPoints - points).clamp(0, nextLevelPoints);

  bool get isTeacher => role == UserRole.teacher;

  @override
  List<Object?> get props => [id, name, email, role, level, points, levelPoints, nextLevelPoints];
}
