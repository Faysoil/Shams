import 'package:flutter_test/flutter_test.dart';
import 'package:shams/hooks.dart';
import 'package:shams/planning.dart';

Hook hook(int id) => Hook(
  id: id,
  hook: 'Question $id',
  hookCourt: 'Question $id',
  accroche: '',
  sourate: 'Test',
  versets: '1',
  reponse: '',
  explication: '',
  extraits: const [],
  source: '',
);

void main() {
  /// Mêmes valeurs que dans NotificationTest.kt et RunnerTests.swift.
  test('créneaux de 6 h, 14 h et 22 h', () {
    expect(Planning.creneau(DateTime(2026, 12, 25, 14, 27)), 62437);
    expect(Planning.creneau(DateTime(2026, 12, 25, 5, 59)), 62435);
    expect(Planning.debutCreneau(62435), DateTime(2026, 12, 24, 22));
    expect(Planning.debutCreneau(62436), DateTime(2026, 12, 25, 6));
    expect(Planning.debutCreneau(62437), DateTime(2026, 12, 25, 14));
  });

  /// Mêmes valeurs que dans RunnerTests.swift.
  test('même ordre que le widget iPhone', () {
    final ids = [for (var i = 1; i <= 10; i++) i];
    expect(
      [for (var n = 62437; n < 62457; n++) Planning.idPour(n, ids)],
      [2, 8, 5, 3, 9, 2, 8, 10, 7, 6, 5, 1, 4, 9, 2, 1, 5, 6, 4, 3],
    );
  });

  test('chaque question une fois par tour, jamais deux fois de suite', () {
    for (final taille in [3, 4, 50]) {
      final ids = [for (var i = 1; i <= taille; i++) i];
      final debut = 60000 ~/ taille * taille;
      final suite = [
        for (var i = 0; i < taille * 200; i++) Planning.idPour(debut + i, ids),
      ];
      for (var i = 0; i < suite.length; i += taille) {
        expect(suite.skip(i).take(taille).toSet(), hasLength(taille));
      }
      for (var i = 1; i < suite.length; i++) {
        expect(suite[i], isNot(suite[i - 1]));
      }
    }
  });

  test('la question suit l’horloge et la notification Android', () {
    var horloge = DateTime(2026, 12, 25, 14, 27);
    final p = Planning(
      hooks: [for (var i = 1; i <= 10; i++) hook(i)],
      maintenant: () => horloge,
    );
    final (ordre, depart) = p.ordre;
    expect(depart, 62437);
    expect(ordre, hasLength(Planning.avance + 1));
    expect(p.prochainChangement, DateTime(2026, 12, 25, 22));
    for (var i = 0; i < 30; i++) {
      expect(p.actuelle.hook.id, ordre[i]);
      expect(p.actuelle.debut, Planning.debutCreneau(depart + i));
      horloge = p.prochainChangement;
    }
  });

  test('une ou deux questions suffisent', () {
    expect(Planning.idPour(62437, [7]), 7);
    expect(
      {
        Planning.idPour(62436, [1, 2]),
        Planning.idPour(62437, [1, 2]),
      },
      {1, 2},
    );
  });
}
