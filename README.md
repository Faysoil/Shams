# Shams

Une question sur le Coran toutes les 3 heures, de 6 h à 21 h, avec sa réponse et les versets.

## Lancer l'app

1. Installer [Flutter](https://docs.flutter.dev/get-started/install) (projet créé avec la version 3.50.4).
2. Dans ce dossier : `flutter pub get`, puis `flutter run`.

Quitter `flutter run` arrête l'app de force, et Android annule alors le prochain changement de question. Rouvre Shams depuis son icône pour le reprogrammer. En mode debug, Réglages contient un bouton pour tester le changement en 2 minutes.

Tests : `flutter test`, et pour la notification, dans le dossier `android` : `./gradlew :app:testDebugUnitTest` (`gradlew.bat` sur Windows).

## Où est quoi

- `assets/Hook.json` : les 180 questions, pas encore relues. Ne jamais changer un `id`, ni enlever la source ou les notes du traducteur (règle de QuranEnc.com).
- `lib/planning.dart` : choisit la question du moment, dans un ordre mélangé sans répétition.
- `lib/screens/` : choix de la notification (page principale sur Android), question du moment, réglages.
- `NotificationShams.kt`, dans `android/app/src/main/kotlin/` : les 3 modèles de notification pour l'écran verrouillé.
- `ios/ShamsWidget/` : le widget iPhone, sous l'heure de l'écran verrouillé (iOS 16 et plus).
- `.github/workflows/iphone.yml` : compile et teste la version iPhone sur un Mac de GitHub.
- `lib/ecran_verrouille.dart` : le lien avec les deux. Une fois la réponse vue, la notification disparaît jusqu'à la question suivante, et le widget iPhone affiche « Prochaine question à … » (l'app le lui dit par l'App Group `group.com.shams.shams`).

Les créneaux de 3 heures sont calculés trois fois, dans `planning.dart`, dans `PlanningNotification.kt` (Android) et dans `ios/ShamsWidget/Planning.swift` (iPhone) : il faut les changer ensemble. L'ordre des questions est calculé dans `planning.dart` et `Planning.swift`.

Le texte arabe utilise les signes Unicode standard (U+08F0 à U+08F2 et U+06DF), nécessaires pour un affichage juste avec la police Amiri Quran.

## À venir

Relecture des questions, onglet Coran, questions en ligne avec Supabase.
