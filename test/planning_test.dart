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
  test('une question toutes les 3 heures, de 6 h à 21 h', () {
    expect(Planning.creneau(DateTime(2026, 12, 25, 14, 27)), 124874);
    expect(Planning.creneau(DateTime(2026, 12, 25, 5, 59)), 124871);
    expect(Planning.creneau(DateTime(2026, 12, 25, 6)), 124872);
    expect(Planning.creneau(DateTime(2026, 12, 25, 23, 59)), 124877);
    expect(Planning.debutCreneau(124871), DateTime(2026, 12, 24, 21));
    expect(Planning.debutCreneau(124872), DateTime(2026, 12, 25, 6));
    expect(Planning.debutCreneau(124874), DateTime(2026, 12, 25, 12));
  });

  /// Mêmes valeurs que dans RunnerTests.swift.
  test('même ordre que le widget iPhone', () {
    final ids = [for (var i = 1; i <= 10; i++) i];
    expect(
      [for (var n = 124874; n < 124894; n++) Planning.idPour(n, ids)],
      [4, 9, 6, 1, 7, 10, 3, 2, 10, 5, 1, 4, 9, 6, 8, 7, 9, 5, 10, 7],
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
    expect(depart, 124874);
    expect(ordre, hasLength(Planning.avance + 1));
    expect(p.prochainChangement, DateTime(2026, 12, 25, 15));
    for (var i = 0; i < 30; i++) {
      expect(p.actuelle.hook.id, ordre[i]);
      expect(p.actuelle.debut, Planning.debutCreneau(depart + i));
      if (i >= 5) {
        expect(
          [for (final r in p.recentes) r.hook.id],
          [for (var j = 1; j <= 5; j++) ordre[i - j]],
        );
      }
      horloge = p.prochainChangement;
    }
  });

  test('une ou deux questions suffisent', () {
    expect(Planning.idPour(124875, [7]), 7);
    expect(
      {
        Planning.idPour(124874, [1, 2]),
        Planning.idPour(124875, [1, 2]),
      },
      {1, 2},
    );
  });
}
