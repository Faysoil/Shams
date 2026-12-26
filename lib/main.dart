import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hooks.dart';
import 'planning.dart';
import 'screens/accueil.dart';
import 'theme.dart';
import 'widget_android.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hooks = await chargerHooks(rootBundle);
  final prefs = await SharedPreferences.getInstance();
  final parWidget = await WidgetAndroid.ouvertParWidget();
  runApp(
    ShamsApp(
      planning: Planning(hooks: hooks, prefs: prefs),
      surQuestion: parWidget,
    ),
  );
}

class ShamsApp extends StatelessWidget {
  const ShamsApp({super.key, required this.planning, this.surQuestion = false});

  final Planning planning;

  /// Ouvre l'app sur la réponse au lieu du choix du widget.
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
