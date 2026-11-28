import 'package:material_ui/material_ui.dart' show DateUtils;

/// Formats d'affichage partagés (en français).
abstract final class Fmt {
  /// 7 → « 07 ».
  static String twoDigits(int n) => n.toString().padLeft(2, '0');

  /// 438 s → « 07:18 ».
  static String duration(Duration d) {
    final total = d.isNegative ? 0 : d.inSeconds;
    return '${twoDigits(total ~/ 60)}:${twoDigits(total % 60)}';
  }

  static String seconds(int s) => duration(Duration(seconds: s));

  /// 0.4 → « 40 % » (espace insécable avant %, usage français).
  static String percent(double ratio) => '${(ratio * 100).round()} %';

  /// 7.25 → « 7,3 ».
  static String decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

  /// « 1 quiz disponible » / « 3 quiz disponibles ».
  static String plural(int n, String singular, [String? plural]) =>
      '$n ${n > 1 ? (plural ?? '${singular}s') : singular}';

  static const _days = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
  static const _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  /// 10:05 → « 10:05 ».
  static String time(DateTime d) => '${twoDigits(d.hour)}:${twoDigits(d.minute)}';

  /// Date et heure lisibles, en heure locale : « aujourd'hui à 10:00 »,
  /// « demain à 08:30 », « lun. 1 déc. à 10:00 ».
  static String dateTime(DateTime value, {DateTime? now}) {
    final d = value.toLocal();
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    final days = DateUtils.dateOnly(d).difference(today).inDays;
    final day = switch (days) {
      0 => 'aujourd’hui',
      1 => 'demain',
      _ => '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
    };
    return '$day à ${time(d)}';
  }

  /// Horaires d'un quiz : « Ouvre demain à 10:00 · ferme demain à 10:30 »,
  /// « Ferme aujourd'hui à 18:00 », ou null sans horaires.
  static String? schedule(DateTime? opensAt, DateTime? closesAt, {DateTime? now}) {
    final parts = [
      if (opensAt != null) 'ouvre ${dateTime(opensAt, now: now)}',
      if (closesAt != null) 'ferme ${dateTime(closesAt, now: now)}',
    ];
    if (parts.isEmpty) return null;
    final text = parts.join(' · ');
    return text[0].toUpperCase() + text.substring(1);
  }

  /// « Amina Ouédraogo » → « Amina ».
  static String firstName(String fullName) => fullName.trim().split(RegExp(r'\s+')).first;
}
