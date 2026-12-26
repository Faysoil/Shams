import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'planning.dart';

/// Les 3 modèles de notification, codés dans `NotificationShams.kt`.
enum Modele {
  minimaliste('Minimaliste', 'La question seule'),
  classique('Classique', 'La question et le verset'),
  illustree('Illustrée', 'Avec une image et un aperçu');

  const Modele(this.nom, this.detail);

  final String nom;
  final String detail;
}

typedef EtatNotification = ({
  Modele? modele,
  bool reglerBatterie,
  bool reglerDemarrage,
});

/// Le lien avec l'écran verrouillé : la notification sur Android, le widget sur
/// iPhone.
class EcranVerrouille {
  static const canal = MethodChannel('shams/widget');

  /// `true` si l'app gère elle-même l'affichage : seulement sur Android.
  static bool get disponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Donne au téléphone l'ordre des questions, pour que l'écran verrouillé
  /// montre la même que l'app.
  static Future<void> synchroniser(Planning p) async {
    if (!disponible) return;
    final (ordre, depart) = p.ordre;
    await canal.invokeMethod<void>('synchroniser', {
      'ordre': ordre,
      'depart': depart,
    });
  }

  /// La réponse du créneau [creneau] vient d'être vue : l'écran verrouillé ne
  /// montre plus rien jusqu'à la question suivante.
  static Future<void> reponseVue(int creneau) async {
    if (!disponible && defaultTargetPlatform != TargetPlatform.iOS) return;
    await canal.invokeMethod<void>('reponseVue', creneau);
  }

  /// Le modèle choisi, ou `null`, et les réglages du téléphone à changer pour que
  /// la question change à l'heure.
  static Future<EtatNotification> etat() async {
    final e = await canal.invokeMapMethod<String, Object?>('etat') ?? const {};
    return (
      modele: Modele.values.asNameMap()[e['modele']],
      reglerBatterie: e['reglerBatterie'] == true,
      reglerDemarrage: e['reglerDemarrage'] == true,
    );
  }

  /// `false` si les notifications sont refusées.
  static Future<bool> activer(Modele m) async =>
      await canal.invokeMethod<bool>('activer', m.name) ?? false;

  static Future<void> desactiver() => canal.invokeMethod<void>('desactiver');

  static Future<void> ouvrirReglagesNotification() =>
      canal.invokeMethod<void>('reglagesNotification');

  /// Ouvre la liste des apps que le téléphone n'endort pas.
  static Future<void> ouvrirBatterie() => canal.invokeMethod<void>('batterie');

  /// Montre la question suivante après [delai], par le même chemin que le vrai
  /// changement. Seulement pour les développeurs.
  static Future<void> testerChangement(Duration delai) =>
      canal.invokeMethod<void>('testerChangement', delai.inSeconds);

  static Future<void> ouvrirDemarrageAuto() =>
      canal.invokeMethod<void>('demarrageAuto');

  /// `true` si l'app vient d'être lancée en touchant la notification.
  static Future<bool> ouvertParNotification() async =>
      disponible &&
      (await canal.invokeMethod<bool>('ouvertParNotification') ?? false);

  /// [action] est appelée quand on touche la notification, l'app étant déjà
  /// ouverte.
  static void surOuverture(VoidCallback? action) => canal.setMethodCallHandler(
    action == null
        ? null
        : (appel) async {
            if (appel.method == 'ouvrirQuestion') action();
          },
  );
}
