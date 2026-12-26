import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../planning.dart';
import '../theme.dart';
import '../widget_android.dart';
import 'choix_widget.dart';
import 'question.dart';
import 'reglages.dart';

/// Les onglets. Se met à jour tout seul quand la question change.
///
/// Sur Android, l'app s'ouvre sur le choix de l'affichage. Ailleurs, cet onglet
/// n'existe pas et elle s'ouvre sur la question.
class Accueil extends StatefulWidget {
  const Accueil({super.key, required this.planning, this.surQuestion = false});

  final Planning planning;
  final bool surQuestion;

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  static int get _ongletQuestion => WidgetAndroid.disponible ? 1 : 0;

  late var _onglet = widget.surQuestion ? _ongletQuestion : 0;
  Timer? _minuteur;
  late final AppLifecycleListener _cycle;

  @override
  void initState() {
    super.initState();
    _cycle = AppLifecycleListener(onRestart: _revenir);
    WidgetAndroid.surOuverture(_montrerQuestion);
    _programmer();
  }

  /// Après un appui sur la notification.
  void _montrerQuestion() {
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() => _onglet = _ongletQuestion);
  }

  void _revenir() => setState(() {
    // Le widget iPhone ne fait que rouvrir l'app : elle revient donc toujours
    // sur la question.
    if (!WidgetAndroid.disponible) _onglet = _ongletQuestion;
    _programmer();
  });

  void _programmer() {
    _minuteur?.cancel();
    final p = widget.planning;
    WidgetAndroid.synchroniser(p);
    _minuteur = Timer(
      p.prochainChangement.difference(p.maintenant()) +
          const Duration(seconds: 1),
      () => setState(_programmer),
    );
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    _cycle.dispose();
    WidgetAndroid.surOuverture(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actuelle = widget.planning.actuelle;
    return Scaffold(
      body: IndexedStack(
        index: _onglet,
        children: [
          if (WidgetAndroid.disponible) const ChoixWidget(),
          QuestionVue(key: ValueKey(actuelle.debut), hook: actuelle.hook),
          const ReglagesVue(),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: nuit,
          indicatorColor: const Color(0xFF4A2E33),
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(color: _couleur(s)),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (s) => texte(13, couleur: _couleur(s), gras: true),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _onglet,
          onDestinationSelected: (i) => setState(() => _onglet = i),
          destinations: [
            if (WidgetAndroid.disponible)
              const NavigationDestination(
                icon: Icon(Icons.lock_clock_outlined),
                label: 'Affichage',
              ),
            const NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined),
              label: 'Question',
            ),
            const NavigationDestination(
              icon: Icon(Icons.tune),
              label: 'Réglages',
            ),
          ],
        ),
      ),
    );
  }

  static Color _couleur(Set<WidgetState> s) =>
      s.contains(WidgetState.selected) ? lueur : const Color(0xFFCDBCB8);
}
