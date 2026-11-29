import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/live/coalescing_refresher.dart';
import 'package:quiz_arena/core/live/live_updates.dart';
import 'package:quiz_arena/core/live/sse_live_updates.dart';

Stream<List<int>> _chunks(List<String> parts) => Stream.fromIterable(parts.map(utf8.encode));

void main() {
  group('Lecture du flux SSE', () {
    test('découpe les événements, même coupés au milieu d’un paquet réseau', () async {
      final events = await SseLiveUpdates.parseSse(
        _chunks([
          'retry: 5000\nevent: ready\ndata: {"quizId":"q1"}\n\n',
          ': ping\n\n',
          'event: attempt_sta',
          'rted\ndata: {}\n\nevent: attempt_submitted\ndata: {}\n\n',
          'event: quiz_closed\ndata: {}\n\n',
        ]),
      ).toList();

      expect(events.map((e) => e.type), [
        LiveEventType.ready,
        LiveEventType.attemptStarted,
        LiveEventType.attemptSubmitted,
        LiveEventType.quizClosed,
      ]);
    });

    test('accepte le Stream<Uint8List> que fournit Dio (cas réel sur téléphone)', () async {
      final bytes = Stream<Uint8List>.fromIterable([utf8.encode('event: ready\ndata: {}\n\n')]);
      final events = await SseLiveUpdates.parseSse(bytes).toList();
      expect(events.single.type, LiveEventType.ready);
    });

    test('ignore les types inconnus et les commentaires', () async {
      final events = await SseLiveUpdates.parseSse(_chunks(['event: autre\ndata: {}\n\n: ping\n\n'])).toList();
      expect(events, isEmpty);
    });

    test('seuls « copie remise » et « quiz fermé » demandent un rechargement', () {
      expect(const LiveEvent(LiveEventType.attemptSubmitted).changesData, isTrue);
      expect(const LiveEvent(LiveEventType.quizClosed).changesData, isTrue);
      expect(const LiveEvent(LiveEventType.attemptStarted).changesData, isFalse);
      expect(const LiveEvent(LiveEventType.ready).changesData, isFalse);
    });

    test('reconnexion : attente doublée à chaque échec, plafonnée à 30 s', () {
      expect([0, 1, 2, 3, 4, 5, 9].map((n) => SseLiveUpdates.backoff(n).inSeconds), [1, 2, 4, 8, 16, 30, 30]);
    });
  });

  group('CoalescingRefresher', () {
    test('une rafale d’événements donne deux rechargements, pas un par événement', () async {
      var calls = 0;
      final gate = Completer<void>();
      final refresher = CoalescingRefresher(() async {
        calls++;
        if (calls == 1) await gate.future;
      });

      final first = refresher.request();
      for (var i = 0; i < 30; i++) {
        unawaited(refresher.request());
      }
      gate.complete();
      await first;

      expect(calls, 2);
    });

    test('après la fin, une nouvelle demande relance un rechargement', () async {
      var calls = 0;
      final refresher = CoalescingRefresher(() async => calls++);
      await refresher.request();
      await refresher.request();
      expect(calls, 2);
    });
  });
}
