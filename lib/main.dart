import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'hooks.dart';
import 'planning.dart';
import 'screens/accueil.dart';
import 'theme.dart';
import 'ecran_verrouille.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hooks = await chargerHooks(rootBundle);
  final parNotification = await EcranVerrouille.ouvertParNotification();
  runApp(
    ShamsApp(
      planning: Planning(hooks: hooks),
      surQuestion: parNotification,
    ),
  );
}

class ShamsApp extends StatelessWidget {
  const ShamsApp({super.key, required this.planning, this.surQuestion = false});

  final Planning planning;

  /// Ouvre l'app sur la réponse au lieu du choix de l'affichage.
  final bool surQuestion;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shams',
      debugShowCheckedModeBanner: false,
      theme: themeShams,
      home: Accueil(planning: planning, surQuestion: surQuestion),
    );
  }
}
