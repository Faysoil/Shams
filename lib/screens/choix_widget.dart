import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../compte_a_rebours.dart';
import '../ecran_verrouille.dart';

const _orange = Color(0xFFE08A3E);
const _noir = Color(0xFF1B1214);
const _clair = Color(0xFFDCCFC9);

/// La page principale sur Android : le choix entre les 3 notifications.
class ChoixWidget extends StatefulWidget {
  const ChoixWidget({
    super.key,
    required this.prochaine,
    required this.maintenant,
  });

  /// L'heure de la question suivante.
  final DateTime prochaine;
  final DateTime Function() maintenant;

  @override
  State<ChoixWidget> createState() => _ChoixWidgetState();
}

class _ChoixWidgetState extends State<ChoixWidget> {
  Modele? _choisi;
  Modele? _affiche;
  var _reglerBatterie = false;
  var _reglerDemarrage = false;
  var _enCours = false;
  late final AppLifecycleListener _cycle;

  Modele get _modele => _choisi ?? _affiche ?? Modele.classique;

  @override
  void initState() {
    super.initState();
    _cycle = AppLifecycleListener(onResume: _lireEtat);
    _lireEtat();
  }

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  Future<void> _lireEtat() async {
    final e = await EcranVerrouille.etat();
    if (!mounted) return;
    setState(() {
      _affiche = e.modele;
      _reglerBatterie = e.reglerBatterie;
      _reglerDemarrage = e.reglerDemarrage;
    });
  }

  Future<void> _valider() async {
    final modele = _modele;
    setState(() => _enCours = true);
    try {
      if (modele == _affiche) {
        await EcranVerrouille.desactiver();
        _dire('La question n’est plus affichée.');
      } else if (await EcranVerrouille.activer(modele)) {
        _dire('C’est fait. Verrouille ton téléphone pour la voir.');
      } else {
        _dire(
          'Les notifications de Shams sont bloquées.',
          SnackBarAction(
            label: 'Autoriser',
            onPressed: EcranVerrouille.ouvrirReglagesNotification,
          ),
        );
      }
      await _lireEtat();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  void _dire(String message, [SnackBarAction? action]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      color: nuit,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        CompteARebours(widget.prochaine, widget.maintenant),
                        Semantics(
                          header: true,
                          child: Text(
                            'Choisis ton modèle',
                            style: titre(32, couleur: Colors.white),
                          ),
                        ),
                        Text(
                          'La question s’affiche sur ton écran verrouillé, '
                          'jusqu’à ce que tu lises la réponse.',
                          style: texte(16, couleur: _clair),
                        ),
                      ],
                    ),
                  ),
                  if (_affiche != null && (_reglerBatterie || _reglerDemarrage))
                    _Reglages(
                      batterie: _reglerBatterie,
                      demarrage: _reglerDemarrage,
                    ),
                  for (final m in Modele.values)
                    _Option(
                      modele: m,
                      choisi: m == _modele,
                      affiche: m == _affiche,
                      choisir: () => setState(() => _choisi = m),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                onPressed: _enCours ? null : _valider,
                style: FilledButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: _noir,
                  minimumSize: const Size.fromHeight(56),
                  textStyle: texte(17, gras: true),
                ),
                child: Text(
                  _modele == _affiche
                      ? 'Ne plus afficher'
                      : 'Afficher sur l’écran verrouillé',
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Certains téléphones endorment les apps fermées, et la question ne change plus.
/// Montre seulement les réglages qui manquent.
class _Reglages extends StatelessWidget {
  const _Reglages({required this.batterie, required this.demarrage});

  final bool batterie;
  final bool demarrage;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
    decoration: BoxDecoration(
      color: _noir,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Facultatif : pour que la question change pile à l’heure, même quand '
          'l’app est fermée.',
          style: texte(15, couleur: _clair),
        ),
        if (batterie)
          _bouton('Ne pas endormir Shams', EcranVerrouille.ouvrirBatterie),
        if (batterie)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Dans la liste, choisis Shams, puis « Ne pas optimiser ».',
              style: texte(14, couleur: _clair),
            ),
          ),
        if (demarrage)
          _bouton(
            'Activer le démarrage automatique',
            EcranVerrouille.ouvrirDemarrageAuto,
          ),
      ],
    ),
  );

  Widget _bouton(String nom, VoidCallback action) => TextButton(
    onPressed: action,
    style: TextButton.styleFrom(
      foregroundColor: lueur,
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
      textStyle: texte(16, gras: true),
    ),
    child: Text(nom),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.modele,
    required this.choisi,
    required this.affiche,
    required this.choisir,
  });

  final Modele modele;
  final bool choisi;
  final bool affiche;
  final VoidCallback choisir;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Semantics(
      button: true,
      selected: choisi,
      child: Material(
        color: const Color(0xFF4A2E33),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: choisi
              ? const BorderSide(color: _orange, width: 3)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: choisir,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _Apercu(modele),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              modele.nom,
                              style: texte(
                                17,
                                couleur: Colors.white,
                                gras: true,
                              ),
                            ),
                            Text(
                              modele.detail,
                              style: texte(14, couleur: _clair),
                            ),
                          ],
                        ),
                      ),
                      if (affiche)
                        Text(
                          'Activée',
                          style: texte(15, couleur: lueur, gras: true),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Un exemple de la notification. Le téléphone garde son propre style.
class _Apercu extends StatelessWidget {
  const _Apercu(this.modele);

  final Modele modele;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1ECEF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 12,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _noir,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.wb_sunny, color: lueur, size: 24),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shams · maintenant',
                      style: texte(13, couleur: encreDouce),
                    ),
                    Text(
                      'Des jeunes endormis 309 ans ?',
                      style: texte(15, gras: true),
                    ),
                    if (modele != Modele.minimaliste)
                      Text('Al-Kahf · v. 9–26', style: texte(14)),
                  ],
                ),
              ),
            ],
          ),
          if (modele == Modele.illustree) ...[
            Text('Ils ont tout quitté pour leur foi.', style: texte(14)),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 2,
                child: Image.asset(
                  'assets/images/caverne.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
