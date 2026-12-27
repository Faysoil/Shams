import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../planning.dart';
import '../theme.dart';
import '../ecran_verrouille.dart';
import 'choix_widget.dart';
import 'question.dart';
import 'recentes.dart';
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
  static int get _ongletQuestion => EcranVerrouille.disponible ? 1 : 0;

  late var _onglet = widget.surQuestion ? _ongletQuestion : 0;

  /// La question du moment est alors cachée par une autre page.
  var _recentesOuvertes = false;
  Timer? _minuteur;
  late final AppLifecycleListener _cycle;

  @override
  void initState() {
    super.initState();
    _cycle = AppLifecycleListener(
      onRestart: _revenir,
      onResume: _signalerReponseVue,
    );
    EcranVerrouille.surOuverture(_montrerQuestion);
    _programmer();
  }

  /// Après un appui sur la notification.
  void _montrerQuestion() {
    Navigator.of(context).popUntil((r) => r.isFirst);
    _ouvrirOnglet(_ongletQuestion);
  }

  void _revenir() {
    // Le widget iPhone ne fait que rouvrir l'app : elle revient donc toujours
    // sur la question.
    if (!EcranVerrouille.disponible) _montrerQuestion();
    setState(_programmer);
  }

  Future<void> _ouvrirRecentes() async {
    final p = widget.planning;
    _recentesOuvertes = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RecentesPage(passages: p.recentes, maintenant: p.maintenant()),
      ),
    );
    _recentesOuvertes = false;
    if (mounted) _signalerReponseVue();
  }

  void _ouvrirOnglet(int onglet) {
    setState(() => _onglet = onglet);
    _signalerReponseVue();
  }

  /// Seulement si la réponse est vraiment à l'écran.
  void _signalerReponseVue() {
    final etat = WidgetsBinding.instance.lifecycleState;
    final devant = etat == null || etat == AppLifecycleState.resumed;
    if (_onglet != _ongletQuestion || _recentesOuvertes || !devant) return;
    final p = widget.planning;
    EcranVerrouille.reponseVue(Planning.creneau(p.maintenant()));
  }

  void _programmer() {
    _minuteur?.cancel();
    final p = widget.planning;
    _signalerReponseVue();
    EcranVerrouille.synchroniser(p);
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
    EcranVerrouille.surOuverture(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actuelle = widget.planning.actuelle;
    return Scaffold(
      body: IndexedStack(
        index: _onglet,
        children: [
          if (EcranVerrouille.disponible)
            ChoixWidget(
              prochaine: widget.planning.prochainChangement,
              maintenant: widget.planning.maintenant,
            ),
          QuestionVue(
            key: ValueKey(actuelle.debut),
            hook: actuelle.hook,
            prochaine: widget.planning.prochainChangement,
            maintenant: widget.planning.maintenant,
            ouvrirRecentes: _ouvrirRecentes,
          ),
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
          onDestinationSelected: _ouvrirOnglet,
          destinations: [
            if (EcranVerrouille.disponible)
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
