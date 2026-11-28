import 'package:material_ui/material_ui.dart' show ValueNotifier;

/// Code d'un lien d'invitation (`/join/<code>`) ouvert avant d'être connecté.
///
/// Le routeur le retient pendant la connexion ou l'inscription, puis y
/// renvoie l'étudiant une fois connecté ; l'écran de connexion l'affiche.
class PendingInvite extends ValueNotifier<String?> {
  PendingInvite() : super(null);

  /// Rend le code en attente et l'oublie.
  String? take() {
    final code = value;
    value = null;
    return code;
  }

  void clear() => value = null;
}
