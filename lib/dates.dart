const _mois = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', //
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];

/// « Aujourd’hui, 14:00 », « Hier, 22:00 » ou « 23 déc., 6:00 ».
String momentRelatif(DateTime t, DateTime maintenant) {
  final ecart = DateTime.utc(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  ).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  final jour = switch (ecart) {
    0 => 'Aujourd’hui',
    1 => 'Hier',
    _ => '${t.day} ${_mois[t.month - 1]}',
  };
  return '$jour, ${t.hour}:${t.minute.toString().padLeft(2, '0')}';
}
