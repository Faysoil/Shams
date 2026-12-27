import 'hooks.dart';

/// Une question et l'heure à laquelle elle est apparue.
typedef Passage = ({Hook hook, DateTime debut});

/// Décide quelle question s'affiche : une nouvelle toutes les 3 heures,
/// de 6 h à 21 h. Celle de 21 h reste toute la nuit.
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
  static const avance = 90 * parJour;

  /// À 6 h, 9 h, 12 h, 15 h, 18 h et 21 h.
  static const parJour = 6;

  final Map<int, Hook> _parId;
  final DateTime Function() maintenant;

  /// Numéro du créneau, calculé sur l'heure locale.
  static int creneau(DateTime t) {
    final jour =
        DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    // Avant 6 h, on est encore dans le créneau de 21 h de la veille.
    return jour * parJour + (t.hour < 6 ? -1 : (t.hour - 6) ~/ 3);
  }

  static DateTime debutCreneau(int n) {
    final j = DateTime.fromMillisecondsSinceEpoch(
      (n ~/ parJour) * Duration.millisecondsPerDay,
      isUtc: true,
    );
    return DateTime(j.year, j.month, j.day, 6 + (n % parJour) * 3);
  }

  /// L'id de la question du créneau [n].
  static int idPour(int n, Iterable<int> ids) =>
      _ordreDuTour(n ~/ ids.length, ids)[n % ids.length];

  static List<int> _ordreDuTour(int tour, Iterable<int> ids) {
    final ordre = _melange(tour, ids);
    // Jamais deux fois la même question de suite entre deux tours.
    if (ordre.length > 2 && ordre.first == _melange(tour - 1, ids).last) {
      ordre.insert(1, ordre.removeAt(0));
    }
    return ordre;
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

  Passage get actuelle => _passage(creneau(maintenant()));

  /// Les 5 questions d'avant, de la plus récente à la plus ancienne : avec
  /// l'actuelle, une journée complète.
  List<Passage> get recentes {
    final n = creneau(maintenant());
    return [for (var i = 1; i < parJour; i++) _passage(n - i)];
  }

  Passage _passage(int n) =>
      (hook: _parId[idPour(n, _parId.keys)]!, debut: debutCreneau(n));

  /// Les prochains ids et le créneau du premier, pour la notification Android.
  (List<int>, int) get ordre {
    final n = creneau(maintenant());
    final ids = _parId.keys;
    final tour = n ~/ ids.length;
    final dernier = (n + avance) ~/ ids.length;
    final suite = [
      for (var t = tour; t <= dernier; t++) ..._ordreDuTour(t, ids),
    ];
    return (suite.skip(n % ids.length).take(avance + 1).toList(), n);
  }
}
