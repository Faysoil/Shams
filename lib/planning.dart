import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'hooks.dart';

/// Une question et l'heure à laquelle elle est apparue.
typedef Passage = ({Hook hook, DateTime debut});

/// Décide quelle question s'affiche : une nouvelle à 6 h, 14 h et 22 h.
///
/// Les questions sont mélangées, puis suivies dans l'ordre. Aucune ne revient
/// avant que toutes soient passées. L'ordre est enregistré sur le téléphone,
/// pour que l'app et le widget montrent toujours la même question.
class Planning {
  Planning({
    required List<Hook> hooks,
    required this._prefs,
    Random? hasard,
    DateTime Function()? maintenant,
  }) : assert(hooks.isNotEmpty),
       _parId = {for (final h in hooks) h.id: h},
       _hasard = hasard ?? Random(),
       maintenant = maintenant ?? DateTime.now;

  static const cleOrdre = 'ordre';
  static const cleDepart = 'depart';
  static const cleConnues = 'connues';

  /// 90 jours d'avance, pour que le widget tourne sans ouvrir l'app.
  static const avance = 270;
  static const maxPassees = 60;

  final Map<int, Hook> _parId;
  final SharedPreferences _prefs;
  final Random _hasard;
  final DateTime Function() maintenant;

  /// Numéro du créneau de 8 heures, calculé sur l'heure locale.
  static int creneau(DateTime t) {
    final jour =
        DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    // Avant 6 h, on est encore dans le créneau de 22 h de la veille.
    return jour * 3 + (t.hour + 2) ~/ 8 - 1;
  }

  static DateTime debutCreneau(int n) {
    final j = DateTime.fromMillisecondsSinceEpoch(
      (n ~/ 3) * Duration.millisecondsPerDay,
      isUtc: true,
    );
    return DateTime(j.year, j.month, j.day, 6 + (n % 3) * 8);
  }

  DateTime get prochainChangement => debutCreneau(creneau(maintenant()) + 1);

  Passage get actuelle {
    final (ordre, depart) = _ordreAJour();
    final i = _position(depart);
    return (hook: _parId[ordre[i]]!, debut: debutCreneau(depart + i));
  }

  /// Les ids dans l'ordre et le créneau du premier, pour le widget.
  (List<int>, int) get ordre => _ordreAJour();

  /// Les questions déjà passées, de la plus récente à la plus ancienne.
  List<Passage> get passees {
    final (ordre, depart) = _ordreAJour();
    return [
      for (var i = _position(depart) - 1; i >= 0; i--)
        (hook: _parId[ordre[i]]!, debut: debutCreneau(depart + i)),
    ];
  }

  /// Jamais négatif, même si l'heure du téléphone recule.
  int _position(int depart) => max(0, creneau(maintenant()) - depart);

  (List<int>, int) _ordreAJour() {
    final enregistre = _prefs.getStringList(cleOrdre) ?? const [];
    var depart = _prefs.getInt(cleDepart) ?? creneau(maintenant());
    var ordre = [for (final id in enregistre) int.parse(id)];
    var change = enregistre.isEmpty;

    // Une question retirée de Hook.json : elle est remplacée sur place, pour ne
    // pas décaler les autres.
    for (var i = 0; i < ordre.length; i++) {
      if (!_parId.containsKey(ordre[i])) {
        final voisines = {
          if (i > 0) ordre[i - 1],
          if (i + 1 < ordre.length) ordre[i + 1],
        };
        final choix = _parId.keys
            .where((id) => !voisines.contains(id))
            .toList();
        final parmi = choix.isEmpty ? _parId.keys.toList() : choix;
        ordre[i] = parmi[_hasard.nextInt(parmi.length)];
        change = true;
      }
    }

    // De nouvelles questions dans Hook.json : elles passent juste après
    // l'actuelle, avant de reprendre les anciennes.
    final connues = {...?_prefs.getStringList(cleConnues)};
    final nouvelles = [
      for (final id in _parId.keys)
        if (!connues.contains('$id')) id,
    ]..shuffle(_hasard);
    if (nouvelles.isNotEmpty && ordre.isNotEmpty) {
      final suivant = min(_position(depart) + 1, ordre.length);
      ordre = [...ordre.take(suivant), ...nouvelles];
      change = true;
    }

    while (ordre.length <= _position(depart) + avance) {
      final tour = _parId.keys.toList()..shuffle(_hasard);
      if (tour.length > 1 && ordre.isNotEmpty && tour.first == ordre.last) {
        tour.add(tour.removeAt(0));
      }
      ordre.addAll(tour);
      change = true;
    }

    final trop = _position(depart) - maxPassees;
    if (trop > 0) {
      ordre = ordre.sublist(trop);
      depart += trop;
      change = true;
    }

    if (change) {
      _prefs.setStringList(cleOrdre, [for (final id in ordre) '$id']);
      _prefs.setInt(cleDepart, depart);
      _prefs.setStringList(cleConnues, [for (final id in _parId.keys) '$id']);
    }
    return (ordre, depart);
  }
}
