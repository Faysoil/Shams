import 'package:material_ui/material_ui.dart';

import '../planning.dart';
import '../theme.dart';
import 'question.dart';
import 'reglages.dart';

/// Les questions des dernières 24 heures, pour retrouver celles qu'on a ratées.
class RecentesPage extends StatelessWidget {
  const RecentesPage({
    super.key,
    required this.passages,
    required this.maintenant,
  });

  final List<Passage> passages;
  final DateTime maintenant;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PageSimple(
      titrePage: 'Questions récentes',
      retour: true,
      enfants: [
        for (final p in passages)
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(body: QuestionVue(hook: p.hook)),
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
                          _quand(p.debut),
                          style: texte(14, couleur: cuivre, gras: true),
                        ),
                        Text(p.hook.hook, style: texte(17, gras: true)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: encreDouce),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  String _quand(DateTime debut) {
    final jour = debut.day == maintenant.day ? 'Aujourd’hui' : 'Hier';
    return '$jour à ${debut.hour} h';
  }
}
