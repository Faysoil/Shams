import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'passees.dart';

class ReglagesVue extends StatelessWidget {
  const ReglagesVue({super.key});

  @override
  Widget build(BuildContext context) => PageSimple(
    titrePage: 'Réglages',
    enfants: [
      for (final (nom, valeur) in const [
        ('Nouvelle question', 'À 6 h, 14 h et 22 h'),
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
    ],
  );
}
