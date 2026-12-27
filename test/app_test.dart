import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shams/hooks.dart';
import 'package:shams/main.dart';
import 'package:shams/planning.dart';
import 'package:shams/screens/question.dart';
import 'package:shams/compte_a_rebours.dart';
import 'package:shams/ecran_verrouille.dart';

void main() {
  testWidgets('Hook.json est valide', (t) async {
    final hooks = (await t.runAsync(() => chargerHooks(rootBundle)))!;
    expect(hooks.map((h) => h.id).toSet(), hasLength(hooks.length));
    for (final h in hooks) {
      expect(h.hookCourt.length, lessThanOrEqualTo(36), reason: h.hookCourt);
      expect(h.extraits, isNotEmpty);
      expect(h.reponse, isNotEmpty);
      expect(h.source, isNotEmpty);
      for (final e in h.extraits) {
        final notes = e.notes;
        expect(notes == null ? e.texte : '${e.texte}\n\n$notes', e.traduction);
        expect(e.texte, isNot(contains('\n')));
      }
    }
  });

  final dans3h = DateTime.now().add(const Duration(hours: 3));

  test('durée courte', () {
    expect([1, 59, 60, 65, 135, 540].map(dureeCourte), [
      '1 min',
      '59 min',
      '1 h',
      '1 h 05',
      '2 h 15',
      '9 h',
    ]);
  });

  testWidgets('l’interprétation s’affiche si elle existe', (t) async {
    t.view.physicalSize = const Size(400, 5000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final brut = (await t.runAsync(
      () => rootBundle.loadString('assets/Hook.json'),
    ))!;
    final j = (jsonDecode(brut) as List).first as Map<String, dynamic>;
    Future<void> montrer(Map<String, dynamic> j) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuestionVue(hook: Hook.fromJson(j), prochaine: dans3h),
        ),
      ),
    );

    await montrer({...j}..remove('interpretation'));
    expect(find.text('L’interprétation'), findsNothing);
    await montrer({...j, 'interpretation': 'Selon Ibn Kathir…'});
    expect(find.text('L’interprétation'), findsOneWidget);
    expect(find.text('Selon Ibn Kathir…'), findsOneWidget);
  });

  testWidgets('chaque question tient sur un écran étroit', (t) async {
    t.view.physicalSize = const Size(320, 9000);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final hooks = (await t.runAsync(() => chargerHooks(rootBundle)))!;
    for (final h in hooks) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuestionVue(key: ValueKey(h.id), hook: h, prochaine: dans3h),
          ),
        ),
      );
      expect(t.takeException(), isNull, reason: 'question ${h.id}');
    }
  });

  late DateTime horloge;
  late Planning p;
  late List<MethodCall> appels;
  late Map<String, Object?> etat;
  late bool autorise;

  Future<void> preparer(WidgetTester t) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    horloge = DateTime(2026, 12, 25, 14, 59, 58);
    p = Planning(
      hooks: (await t.runAsync(() => chargerHooks(rootBundle)))!,
      maintenant: () => horloge,
    );
    appels = [];
    etat = {'modele': null, 'reglerBatterie': true, 'reglerDemarrage': true};
    autorise = true;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      EcranVerrouille.canal,
      (appel) async {
        appels.add(appel);
        switch (appel.method) {
          case 'etat':
            return etat;
          case 'activer':
            if (autorise) etat['modele'] = appel.arguments;
            return autorise;
          case 'desactiver':
            etat['modele'] = null;
        }
        return null;
      },
    );
  }

  /// Les créneaux dont la réponse a été signalée comme vue.
  List<Object?> vues() => [
    for (final a in appels)
      if (a.method == 'reponseVue') a.arguments,
  ];

  const bouton = 'Afficher sur l’écran verrouillé';

  testWidgets(
    's’ouvre sur le choix, un appui sur la notification mène à la réponse',
    (t) async {
      await preparer(t);
      await t.pumpWidget(ShamsApp(planning: p));
      await t.pumpAndSettle();
      expect(find.text('Choisis ton modèle'), findsOneWidget);
      expect(find.text('Prochaine question dans 1 min'), findsOneWidget);
      expect(find.text(p.actuelle.hook.hook), findsNothing);
      final (ordre, depart) = p.ordre;
      expect(appels.firstWhere((a) => a.method == 'synchroniser').arguments, {
        'ordre': ordre,
        'depart': depart,
      });
      expect(vues(), isEmpty);

      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        'shams/widget',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('ouvrirQuestion'),
        ),
        (_) {},
      );
      await t.pumpAndSettle();
      expect(find.text('Choisis ton modèle'), findsNothing);
      expect(find.text(p.actuelle.hook.hook), findsOneWidget);
      expect(vues(), [Planning.creneau(horloge)]);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('activer, changer de modèle, puis retirer', (t) async {
    await preparer(t);
    await t.pumpWidget(ShamsApp(planning: p));
    await t.pumpAndSettle();
    expect(find.text('Activée'), findsNothing);
    expect(find.text('Activer le démarrage automatique'), findsNothing);

    await t.tap(find.text(bouton));
    await t.pumpAndSettle();
    expect(etat['modele'], 'classique');
    expect(find.textContaining('Verrouille ton téléphone'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Activer le démarrage automatique'),
      100,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Activer le démarrage automatique'));
    expect(appels.map((a) => a.method), contains('demarrageAuto'));
    await t.ensureVisible(find.text('Ne pas endormir Shams'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ne pas endormir Shams'));
    expect(appels.last.method, 'batterie');

    // Au retour, un réglage fait disparaît de la liste.
    etat['reglerBatterie'] = false;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('Ne pas endormir Shams'), findsNothing);
    expect(find.text('Activer le démarrage automatique'), findsOneWidget);

    await t.scrollUntilVisible(find.text('Illustrée'), 200);
    await t.pumpAndSettle();
    await t.tap(find.text('Illustrée'));
    await t.pumpAndSettle();
    await t.tap(find.text(bouton));
    await t.pumpAndSettle();
    expect(etat['modele'], 'illustree');
    expect(find.text('Activée'), findsOneWidget);

    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await t.tap(find.text('Ne plus afficher'));
    await t.pumpAndSettle();
    expect(etat['modele'], null);
    expect(find.text(bouton), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('notifications refusées : on mène au réglage', (t) async {
    await preparer(t);
    autorise = false;
    await t.pumpWidget(ShamsApp(planning: p));
    await t.pumpAndSettle();
    await t.tap(find.text(bouton));
    await t.pumpAndSettle();
    expect(find.text('Activée'), findsNothing);
    await t.tap(find.text('Autoriser'));
    await t.pumpAndSettle();
    expect(appels.map((a) => a.method), contains('reglagesNotification'));
    expect(t.takeException(), isNull);
  });

  testWidgets('question du moment et réglages', (t) async {
    await preparer(t);
    final premiere = p.actuelle.hook.hook;
    await t.pumpWidget(ShamsApp(planning: p, surQuestion: true));
    expect(find.text(premiere), findsOneWidget);
    expect(vues(), [124874]);
    await t.drag(find.byType(ListView).first, const Offset(0, -500));
    await t.pump();
    expect(find.text('La réponse'), findsOneWidget);

    expect(find.text('Prochaine question dans 1 min'), findsOneWidget);

    // À 15 h, la question change toute seule.
    horloge = DateTime(2026, 12, 25, 15, 0, 1);
    await t.pump(const Duration(seconds: 3));
    expect(p.actuelle.hook.hook, isNot(premiere));
    expect(find.text(p.actuelle.hook.hook), findsOneWidget);
    expect(find.text(premiere), findsNothing);
    expect(vues(), [124874, 124875]);
    expect(find.text('Prochaine question dans 3 h'), findsOneWidget);
    horloge = DateTime(2026, 12, 25, 15, 44, 59, 500);
    await t.pump(const Duration(seconds: 60));
    expect(find.text('Prochaine question dans 2 h 16'), findsOneWidget);
    horloge = DateTime(2026, 12, 25, 15, 45);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Prochaine question dans 2 h 15'), findsOneWidget);

    expect(find.text('Passées'), findsNothing);
    await t.tap(find.text('Réglages'));
    await t.pumpAndSettle();
    expect(find.text('Nouvelle question'), findsOneWidget);
    expect(find.text('Sous l’heure'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('questions récentes : on retrouve celles qu’on a ratées', (
    t,
  ) async {
    await preparer(t);
    t.view.physicalSize = const Size(360, 1800);
    await t.pumpWidget(ShamsApp(planning: p, surQuestion: true));
    final recentes = p.recentes;
    expect(vues(), [124874]);
    await t.tap(find.byTooltip('Questions récentes'));
    await t.pumpAndSettle();
    // Il est 14 h 59 : la question actuelle est celle de midi.
    expect(find.text('Aujourd’hui à 9 h'), findsOneWidget);
    expect(find.text('Aujourd’hui à 6 h'), findsOneWidget);
    expect(find.text('Hier à 21 h'), findsOneWidget);
    expect(find.text(p.actuelle.hook.hook), findsNothing);

    // La nouvelle question arrive derrière cette page : elle n'est pas vue.
    horloge = DateTime(2026, 12, 25, 15, 0, 1);
    await t.pump(const Duration(seconds: 3));
    expect(vues(), [124874]);

    await t.tap(find.text(recentes.first.hook.hook));
    await t.pumpAndSettle();
    expect(find.text('La réponse'), findsOneWidget);
    expect(find.textContaining('Prochaine question'), findsNothing);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.text(p.actuelle.hook.hook), findsOneWidget);
    expect(vues(), [124874, 124875]);
    expect(t.takeException(), isNull);
  });

  testWidgets('une question qui change en arrière-plan n’est pas vue', (
    t,
  ) async {
    await preparer(t);
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    await t.pumpWidget(ShamsApp(planning: p));
    await t.pumpAndSettle();
    await t.tap(find.text('Question'));
    await t.pump();
    expect(vues(), [124874]);

    for (final e in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(e);
    }
    horloge = DateTime(2026, 12, 25, 15, 0, 1);
    await t.pump(const Duration(seconds: 3));
    expect(vues(), [124874]);

    for (final e in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(e);
    }
    await t.pump();
    expect(vues(), [124874, 124875]);
  });

  testWidgets('iPhone : la question d’abord, le widget expliqué', (t) async {
    await preparer(t);
    await t.pumpWidget(ShamsApp(planning: p));
    await t.pump();
    expect(find.text(p.actuelle.hook.hook), findsOneWidget);
    expect(find.text('Affichage'), findsNothing);
    expect(appels.map((a) => a.method), ['reponseVue']);

    await t.tap(find.text('Réglages'));
    await t.pumpAndSettle();
    expect(find.text('Sous l’heure'), findsOneWidget);

    // Un appui sur le widget ramène l'app au premier plan, sur la question.
    for (final e in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(e);
    }
    await t.pump();
    expect(find.text(p.actuelle.hook.hook), findsOneWidget);
    expect(find.text('Sous l’heure'), findsNothing);
    expect(t.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
