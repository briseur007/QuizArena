import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../core/config/app_config.dart';
import '../../../../core/router/routes.dart';

/// Lien d'invitation à un cours, partagé par l'enseignant.
///
/// - Web : lien vers l'app web elle-même (`…/#/join/MOBL3A`), ouvert tel quel.
/// - Mobile : lien vers l'API (`…/join/MOBL3A`). Avant l'association du lien
///   à l'app (Android App Links, après le déploiement), il ouvre une page qui
///   affiche le code à saisir.
abstract final class InviteLink {
  static String forCode(String code, {Uri? webBase}) {
    if (kIsWeb || webBase != null) {
      final base = webBase ?? Uri.base;
      return '${base.origin}/#${Routes.join(code)}';
    }
    return '${AppConfig.apiUrl}${Routes.join(code)}';
  }

  /// Message prêt à envoyer (WhatsApp, SMS…).
  static String message({required String courseName, required String code, Uri? webBase}) =>
      'Rejoins le cours « $courseName » sur QuizArena : ${forCode(code, webBase: webBase)}\n'
      'Ou saisis le code $code dans « Rejoindre un cours ».';
}
