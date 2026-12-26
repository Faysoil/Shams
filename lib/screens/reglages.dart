import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ecran_verrouille.dart';
import '../theme.dart';

class ReglagesVue extends StatelessWidget {
  const ReglagesVue({super.key});

  @override
  Widget build(BuildContext context) => PageSimple(
    titrePage: 'Réglages',
    enfants: [
      for (final (nom, valeur) in const [
        ('Nouvelle question', 'Toutes les 3 h, de 6 h à 21 h'),
        ('Langue', 'Français'),
      ])
        Ligne(
          child: Row(
            spacing: 16,
            children: [
              Expanded(child: Text(nom, style: texte(17, gras: true))),
              Flexible(
                child: Text(
                  valeur,
                  textAlign: TextAlign.end,
                  style: texte(17, couleur: encreDouce),
                ),
              ),
            ],
          ),
        ),
      if (kDebugMode && EcranVerrouille.disponible) const _TestChangement(),
      if (defaultTargetPlatform == TargetPlatform.iOS) const _SousLHeure(),
    ],
  );
}

/// Absent de la version publiée : vérifie sans attendre 3 heures que le téléphone
/// laisse la question changer quand l'app est fermée.
class _TestChangement extends StatelessWidget {
  const _TestChangement();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: OutlinedButton(
      onPressed: () {
        EcranVerrouille.testerChangement(const Duration(minutes: 2));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ferme l’app et verrouille : la question change dans 2 minutes.',
            ),
          ),
        );
      },
      child: const Text('Tester le changement (2 min)'),
    ),
  );
}

/// Sur iPhone, seul l'utilisateur peut ajouter le widget.
class _SousLHeure extends StatelessWidget {
  const _SousLHeure();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text('Sous l’heure', style: titre(24)),
        for (final (i, etape) in const [
          'Appuie longuement sur ton écran verrouillé.',
          'Touche « Personnaliser », puis l’écran verrouillé.',
          'Touche la zone sous l’heure et choisis Shams.',
        ].indexed)
          Text('${i + 1}. $etape', style: texte(17, couleur: encreDouce)),
      ],
    ),
  );
}

/// Fond blanc, grand titre, puis des lignes.
class PageSimple extends StatelessWidget {
  const PageSimple({super.key, required this.titrePage, required this.enfants});

  final String titrePage;
  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        children: [
          Semantics(header: true, child: Text(titrePage, style: titre(34))),
          const SizedBox(height: 10),
          ...enfants,
        ],
      ),
    ),
  );
}

class Ligne extends StatelessWidget {
  const Ligne({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 18),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: trait)),
    ),
    child: child,
  );
}
