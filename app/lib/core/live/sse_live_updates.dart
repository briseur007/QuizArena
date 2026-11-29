import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb, visibleForTesting;

import 'live_updates.dart';

/// Temps réel par Server-Sent Events (`GET /quizzes/:id/live`).
///
/// Passe par le Dio principal : l'intercepteur ajoute le jeton et le
/// renouvelle si besoin. Reconnexion avec attente croissante (1 s, 2 s, 4 s…
/// 30 s au plus) ; un 404 (quiz supprimé ou plus visible) arrête le flux.
///
/// Sur le web, le client HTTP de Dio ne lit pas une réponse au fil de l'eau :
/// on se rabat sur un rechargement périodique.
class SseLiveUpdates implements LiveUpdates {
  SseLiveUpdates(this._dio, {this.pollInterval = const Duration(seconds: 10)});

  final Dio _dio;
  final Duration pollInterval;

  /// Le serveur envoie un battement toutes les 20 s : sans rien pendant 50 s,
  /// la connexion est considérée comme morte.
  static const silenceTimeout = Duration(seconds: 50);
  static const _maxBackoff = Duration(seconds: 30);

  @override
  Stream<LiveEvent> quizEvents(String quizId) {
    if (kIsWeb) {
      return Stream.periodic(pollInterval, (_) => const LiveEvent(LiveEventType.attemptSubmitted));
    }

    late final StreamController<LiveEvent> controller;
    CancelToken? cancelToken;
    var cancelled = false;

    Future<void> run() async {
      var failures = 0;
      while (!cancelled) {
        cancelToken = CancelToken();
        try {
          final response = await _dio.get<ResponseBody>(
            '/quizzes/$quizId/live',
            cancelToken: cancelToken,
            options: Options(responseType: ResponseType.stream, headers: {'Accept': 'text/event-stream'}),
          );
          await for (final event in parseSse(response.data!.stream).timeout(silenceTimeout)) {
            if (event.type == LiveEventType.ready) failures = 0;
            controller.add(event);
          }
        } on DioException catch (e) {
          if (cancelled || CancelToken.isCancel(e)) return;
          if (e.response?.statusCode == 404) {
            await controller.close();
            return;
          }
        } on TimeoutException {
          cancelToken?.cancel();
        } catch (e) {
          // Coupure réseau pendant la lecture : on retente plus bas.
          debugPrint('Temps réel : connexion perdue ($e)');
        }
        if (cancelled) return;
        controller.add(const LiveEvent(LiveEventType.disconnected));
        await Future<void>.delayed(backoff(failures++));
      }
    }

    controller = StreamController<LiveEvent>(
      onListen: run,
      onCancel: () {
        cancelled = true;
        cancelToken?.cancel();
      },
    );
    return controller.stream;
  }

  /// 1 s, 2 s, 4 s… plafonné à 30 s.
  @visibleForTesting
  static Duration backoff(int failures) => Duration(seconds: min(pow(2, failures).toInt(), _maxBackoff.inSeconds));

  /// Découpe un flux SSE en événements (`event:` + `data:`, séparés par une
  /// ligne vide). Les commentaires (`: ping`) et les types inconnus sont ignorés.
  @visibleForTesting
  static Stream<LiveEvent> parseSse(Stream<List<int>> bytes) async* {
    String? name;
    // Dio fournit un Stream<Uint8List> : sans cast, utf8.decoder (List<int>)
    // échoue à l'exécution (covariance des génériques).
    await for (final line in bytes.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.isEmpty) {
        final type = _types[name];
        if (type != null) yield LiveEvent(type);
        name = null;
      } else if (line.startsWith('event:')) {
        name = line.substring(6).trim();
      }
    }
  }

  static const _types = {
    'ready': LiveEventType.ready,
    'attempt_started': LiveEventType.attemptStarted,
    'attempt_submitted': LiveEventType.attemptSubmitted,
    'quiz_closed': LiveEventType.quizClosed,
  };
}
