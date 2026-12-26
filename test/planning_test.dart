import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shams/dates.dart';
import 'package:shams/hooks.dart';
import 'package:shams/planning.dart';
import 'package:shared_preferences/shared_preferences.dart';

Hook h(int id) => Hook(
  id: id,
  hook: 'q$id',
  hookCourt: 'q$id',
  accroche: '',
  sourate: 's',
  versets: '1-2', //
  reponse: '',
  explication: '',
  extraits: const [],
  source: '',
);

void main() {
  late DateTime horloge;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    horloge = DateTime(2026, 12, 25, 14, 27);
  });

  Planning creer(int n, {int graine = 1}) => Planning(
    hooks: [for (var i = 1; i <= n; i++) h(i)],
    prefs: prefs,
    hasard: Random(graine),
    maintenant: () => horloge,
  );

  test('les créneaux commencent à 6 h, 14 h et 22 h', () {
    DateTime debut(int hh, int mm) =>
        Planning.debutCreneau(Planning.creneau(DateTime(2026, 12, 25, hh, mm)));
    expect(debut(5, 59), DateTime(2026, 12, 24, 22));
    expect(debut(0, 0), DateTime(2026, 12, 24, 22));
    expect(debut(6, 0), DateTime(2026, 12, 25, 6));
    expect(debut(13, 59), DateTime(2026, 12, 25, 6));
    expect(debut(14, 0), DateTime(2026, 12, 25, 14));
    expect(debut(22, 0), DateTime(2026, 12, 25, 22));
    // Mêmes valeurs que dans WidgetsTest.kt.
    expect(Planning.creneau(DateTime(2026, 12, 25, 14, 27)), 62437);
    expect(Planning.creneau(DateTime(2026, 12, 25, 5, 59)), 62435);
    expect(creer(3).prochainChangement, DateTime(2026, 12, 25, 22));
  });

  test('toutes les questions passent avant une répétition', () {
    final p = creer(10);
    final vues = <int>[];
    for (var i = 0; i < 40; i++) {
      vues.add(p.actuelle.hook.id);
      horloge = p.prochainChangement;
    }
    for (var t = 0; t < 4; t++) {
      expect(vues.sublist(t * 10, t * 10 + 10).toSet(), hasLength(10));
    }
    for (var i = 1; i < vues.length; i++) {
      expect(vues[i], isNot(vues[i - 1]));
    }
  });

  test('la question reste la même après un redémarrage', () {
    final avant = creer(10).actuelle.hook.id;
    expect(creer(10, graine: 99).actuelle.hook.id, avant);
  });

  test('les questions passées sont dans le bon ordre', () {
    final p = creer(5);
    final premiere = p.actuelle;
    expect(p.passees, isEmpty);
    horloge = p.prochainChangement;
    final deuxieme = p.actuelle;
    horloge = p.prochainChangement;
    expect(p.passees, [deuxieme, premiere]);
  });

  test('longue absence : historique limité, question stable', () {
    final p = creer(4);
    p.actuelle;
    horloge = horloge.add(const Duration(days: 400));
    final q = p.actuelle;
    expect(p.passees.length, Planning.maxPassees);
    expect(p.actuelle, q);
    expect(creer(4, graine: 7).actuelle.hook.id, q.hook.id);
  });

  test('une question retirée ou ajoutée ne casse rien', () {
    creer(6).actuelle;
    final p = creer(3);
    for (var i = 0; i < 30; i++) {
      final id = p.actuelle.hook.id;
      expect(id, lessThanOrEqualTo(3));
      horloge = p.prochainChangement;
      expect(p.actuelle.hook.id, isNot(id));
    }
    creer(8).actuelle;
  });

  test('les nouvelles questions passent avant les anciennes', () {
    final actuelle = creer(3).actuelle.hook.id;
    final p = creer(13);
    expect(p.actuelle.hook.id, actuelle);
    final suite = <int>{};
    for (var i = 0; i < 10; i++) {
      horloge = p.prochainChangement;
      suite.add(p.actuelle.hook.id);
    }
    expect(suite, {for (var i = 4; i <= 13; i++) i});
  });

  test('heure qui recule et question unique', () {
    final p = creer(1);
    p.actuelle;
    horloge = horloge.subtract(const Duration(days: 2));
    expect(p.actuelle.hook.id, 1);
    expect(p.passees, isEmpty);
  });

  test('dates en français', () {
    expect(
      momentRelatif(DateTime(2026, 12, 25, 6), horloge),
      'Aujourd’hui, 6:00',
    );
    expect(momentRelatif(DateTime(2026, 12, 24, 22), horloge), 'Hier, 22:00');
    expect(
      momentRelatif(DateTime(2026, 12, 23, 14), horloge),
      '23 déc., 14:00',
    );
  });
}
