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

class WidgetAndroid {
  static const canal = MethodChannel('shams/widget');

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

  /// Le modèle affiché, ou `null`, et si c'est un téléphone Xiaomi.
  static Future<({Modele? modele, bool xiaomi})> etat() async {
    final e = await canal.invokeMapMethod<String, Object?>('etat') ?? const {};
    return (
      modele: Modele.values.asNameMap()[e['modele']],
      xiaomi: e['xiaomi'] == true,
    );
  }

  /// `false` si les notifications sont refusées.
  static Future<bool> activer(Modele m) async =>
      await canal.invokeMethod<bool>('activer', m.name) ?? false;

  static Future<void> desactiver() => canal.invokeMethod<void>('desactiver');

  static Future<void> ouvrirReglagesNotification() =>
      canal.invokeMethod<void>('reglagesNotification');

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
