import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../compte_a_rebours.dart';
import '../hooks.dart';
import '../theme.dart';

/// La question, sa réponse, l'histoire et les versets.
class QuestionVue extends StatelessWidget {
  const QuestionVue({
    super.key,
    required this.hook,
    this.prochaine,
    this.maintenant = DateTime.now,
    this.ouvrirRecentes,
  });

  final Hook hook;

  /// L'heure de la question suivante, ou `null` pour une question passée.
  final DateTime? prochaine;
  final DateTime Function() maintenant;
  final VoidCallback? ouvrirRecentes;

  @override
  Widget build(BuildContext context) {
    final extraits = hook.extraits;
    final prochaine = this.prochaine;
    final ouvrirRecentes = this.ouvrirRecentes;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              _Entete(hook: hook),
              Positioned(
                top: MediaQuery.paddingOf(context).top + 2,
                left: 22,
                right: 10,
                child: prochaine == null
                    ? const Align(
                        alignment: Alignment.centerLeft,
                        child: BackButton(color: Colors.white),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: CompteARebours(prochaine, maintenant),
                          ),
                          if (ouvrirRecentes != null)
                            IconButton(
                              onPressed: ouvrirRecentes,
                              tooltip: 'Questions récentes',
                              color: Colors.white,
                              icon: const Icon(Icons.history),
                            ),
                        ],
                      ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 26,
              children: [
                _Bloc(titreBloc: 'La réponse', corps: hook.reponse, taille: 18),
                if (extraits.isNotEmpty) _Verset(hook.sourate, extraits.first),
                _Bloc(titreBloc: 'L’histoire', corps: hook.explication),
                for (final e in extraits.skip(1)) _Verset(hook.sourate, e),
                if (hook.interpretation case final interpretation?)
                  _Bloc(titreBloc: 'L’interprétation', corps: interpretation),
                Text(hook.source, style: texte(14, couleur: encreDouce)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Entete extends StatelessWidget {
  const _Entete({required this.hook});

  final Hook hook;

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    return Container(
      constraints: const BoxConstraints(minHeight: 350),
      decoration: const BoxDecoration(
        color: nuit,
        image: DecorationImage(
          image: AssetImage('assets/images/mosquee.png'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color(0x9E1B1214), BlendMode.srcOver),
        ),
      ),
      padding: EdgeInsets.fromLTRB(22, haut + 8, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const SizedBox(height: 128),
          Text(
            'Sourate ${hook.reference}',
            style: texte(15, couleur: lueur, gras: true),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(hook.hook, style: titre(34, couleur: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _Bloc extends StatelessWidget {
  const _Bloc({required this.titreBloc, required this.corps, this.taille = 17});

  final String titreBloc;
  final String corps;
  final double taille;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Semantics(header: true, child: Text(titreBloc, style: titre(23))),
      Text(corps, style: texte(taille)),
    ],
  );
}

class _Verset extends StatelessWidget {
  const _Verset(this.sourate, this.extrait);

  final String sourate;
  final Extrait extrait;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(
        extrait.arabe,
        textDirection: TextDirection.rtl,
        locale: const Locale('ar'),
        style: const TextStyle(
          fontFamily: coran,
          fontSize: 25,
          height: 2.1,
          color: encre,
        ),
      ),
      Text(extrait.texte, style: texte(16)),
      if (extrait.notes case final notes?)
        Text(notes, style: texte(13, couleur: encreDouce)),
      Text(
        '$sourate, verset ${extrait.verset}',
        style: texte(14, couleur: cuivre, gras: true),
      ),
    ],
  );
}
