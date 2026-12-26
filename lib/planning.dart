import 'hooks.dart';

/// Une question et l'heure à laquelle elle est apparue.
typedef Passage = ({Hook hook, DateTime debut});

/// Décide quelle question s'affiche : une nouvelle à 6 h, 14 h et 22 h.
///
/// Les questions sont mélangées à chaque tour, et aucune ne revient avant la fin
/// du tour. L'ordre dépend seulement de la date et des ids : le widget iPhone
/// (`ios/ShamsWidget/Planning.swift`) refait le même calcul et trouve la même
/// question, sans rien échanger avec l'app.
class Planning {
  Planning({required List<Hook> hooks, DateTime Function()? maintenant})
    : assert(hooks.isNotEmpty),
      _parId = {for (final h in hooks) h.id: h},
      maintenant = maintenant ?? DateTime.now;

  /// 90 jours d'avance, pour que l'écran verrouillé d'Android suive sans ouvrir
  /// l'app.
  static const avance = 270;

  final Map<int, Hook> _parId;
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

  /// L'id de la question du créneau [n].
  static int idPour(int n, Iterable<int> ids) {
    final tour = n ~/ ids.length;
    final ordre = _melange(tour, ids);
    // Jamais deux fois la même question de suite entre deux tours.
    if (ordre.length > 2 && ordre.first == _melange(tour - 1, ids).last) {
      ordre.insert(1, ordre.removeAt(0));
    }
    return ordre[n % ids.length];
  }

  static List<int> _melange(int tour, Iterable<int> ids) {
    final cles = {for (final id in ids) id: _cle(tour, id)};
    return ids.toList()..sort((a, b) {
      final c = cles[a]!.compareTo(cles[b]!);
      return c != 0 ? c : a.compareTo(b);
    });
  }

  /// Un nombre de 32 bits qui semble tiré au hasard, mais toujours le même.
  static int _cle(int tour, int id) {
    const masque = 0xFFFFFFFF;
    var x = (tour * 0x9E3779B1 + id * 0x85EBCA77) & masque;
    x = ((x ^ (x >> 15)) * 0x2C1B3C6D) & masque;
    x = ((x ^ (x >> 12)) * 0x297A2D39) & masque;
    return x ^ (x >> 15);
  }

  DateTime get prochainChangement => debutCreneau(creneau(maintenant()) + 1);

  Passage get actuelle {
    final n = creneau(maintenant());
    return (hook: _parId[idPour(n, _parId.keys)]!, debut: debutCreneau(n));
  }

  /// Les prochains ids et le créneau du premier, pour la notification Android.
  (List<int>, int) get ordre {
    final n = creneau(maintenant());
    return ([for (var i = 0; i <= avance; i++) idPour(n + i, _parId.keys)], n);
  }
}
