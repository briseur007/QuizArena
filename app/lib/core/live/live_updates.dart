/// Fonctionnalité avancée « temps réel » : contrat, sans Flutter ni Dio.
///
/// Les blocs qui affichent des données partagées (rapport de l'enseignant,
/// classement) écoutent les événements d'un quiz et se rechargent quand un
/// autre appareil change quelque chose (un étudiant remet sa copie…).
library;

enum LiveEventType {
  /// Connexion établie (ou rétablie : des événements ont pu être manqués).
  ready,
  attemptStarted,
  attemptSubmitted,
  quizClosed,

  /// Connexion perdue ; une reconnexion est programmée.
  disconnected,
}

final class LiveEvent {
  const LiveEvent(this.type);

  final LiveEventType type;

  /// Les données affichées ont pu changer : il faut recharger.
  bool get changesData => type == LiveEventType.attemptSubmitted || type == LiveEventType.quizClosed;

  @override
  bool operator ==(Object other) => other is LiveEvent && other.type == type;

  @override
  int get hashCode => type.hashCode;

  @override
  String toString() => 'LiveEvent($type)';
}

abstract interface class LiveUpdates {
  /// Événements du quiz [quizId], avec reconnexion automatique, jusqu'à
  /// l'annulation de l'abonnement.
  Stream<LiveEvent> quizEvents(String quizId);
}
