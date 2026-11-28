import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/utils/formatters.dart';

void main() {
  final now = DateTime(2026, 11, 28, 9, 15); // samedi

  group('Fmt.dateTime', () {
    test('aujourd’hui, demain, puis jour et mois abrégés', () {
      expect(Fmt.dateTime(DateTime(2026, 11, 28, 10, 5), now: now), 'aujourd’hui à 10:05');
      expect(Fmt.dateTime(DateTime(2026, 11, 29, 8, 30), now: now), 'demain à 08:30');
      expect(Fmt.dateTime(DateTime(2026, 12, 1, 10), now: now), 'mar. 1 déc. à 10:00');
    });
  });

  group('Fmt.schedule', () {
    test('sans horaires : null', () => expect(Fmt.schedule(null, null, now: now), isNull));

    test('ouverture et fermeture', () {
      expect(
        Fmt.schedule(DateTime(2026, 11, 29, 10), DateTime(2026, 11, 29, 10, 30), now: now),
        'Ouvre demain à 10:00 · ferme demain à 10:30',
      );
    });

    test('fermeture seule', () {
      expect(Fmt.schedule(null, DateTime(2026, 11, 28, 18), now: now), 'Ferme aujourd’hui à 18:00');
    });
  });
}
