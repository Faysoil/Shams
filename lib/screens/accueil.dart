import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../planning.dart';
import '../theme.dart';
import '../widget_android.dart';
import 'choix_widget.dart';
import 'passees.dart';
import 'question.dart';
import 'reglages.dart';

/// Les onglets. Se met à jour tout seul quand la question change.
///
/// Sur Android, l'app s'ouvre sur le choix du widget. Ailleurs, cet onglet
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
    _cycle = AppLifecycleListener(onResume: () => setState(_programmer));
    WidgetAndroid.surOuverture(_montrerQuestion);
    _programmer();
  }

  /// Après un appui sur le widget.
  void _montrerQuestion() {
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() => _onglet = _ongletQuestion);
  }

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
    final p = widget.planning;
    final actuelle = p.actuelle;
    return Scaffold(
      body: IndexedStack(
        index: _onglet,
        children: [
          if (WidgetAndroid.disponible) const ChoixWidget(),
          QuestionVue(key: ValueKey(actuelle.debut), hook: actuelle.hook),
          PasseesVue(passees: p.passees, maintenant: p.maintenant()),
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
                icon: Icon(Icons.widgets_outlined),
                label: 'Widget',
              ),
            const NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              label: 'Question',
            ),
            const NavigationDestination(
              icon: Icon(Icons.schedule),
              label: 'Passées',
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
