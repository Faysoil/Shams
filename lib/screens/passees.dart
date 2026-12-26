import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../dates.dart';
import '../planning.dart';
import '../theme.dart';
import 'question.dart';

class PasseesVue extends StatelessWidget {
  const PasseesVue({
    super.key,
    required this.passees,
    required this.maintenant,
  });

  final List<Passage> passees;
  final DateTime maintenant;

  @override
  Widget build(BuildContext context) {
    return PageSimple(
      titrePage: 'Questions passées',
      enfants: [
        if (passees.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Rien pour l’instant. Chaque question remplacée arrive ici.',
              style: texte(17, couleur: encreDouce),
            ),
          ),
        for (final p in passees)
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuestionPage(hook: p.hook),
              ),
            ),
            child: Ligne(
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          momentRelatif(p.debut, maintenant),
                          style: texte(14, couleur: encreDouce),
                        ),
                        Text(p.hook.hook, style: titre(21)),
                        Text(
                          p.hook.reference,
                          style: texte(14, couleur: cuivre, gras: true),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: cuivre),
                ],
              ),
            ),
          ),
      ],
    );
  }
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
