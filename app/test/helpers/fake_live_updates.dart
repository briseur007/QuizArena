import 'dart:async';

import 'package:quiz_arena/core/live/live_updates.dart';

/// Flux temps réel piloté par le test : `emit(...)` simule un événement serveur.
class FakeLiveUpdates implements LiveUpdates {
  final _controller = StreamController<LiveEvent>.broadcast();
  final watched = <String>[];

  @override
  Stream<LiveEvent> quizEvents(String quizId) {
    watched.add(quizId);
    return _controller.stream;
  }

  void emit(LiveEventType type) => _controller.add(LiveEvent(type));

  bool get hasListener => _controller.hasListener;
}
