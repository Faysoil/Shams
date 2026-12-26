import 'dart:convert';

import 'package:flutter/services.dart';

class Extrait {
  const Extrait({
    required this.verset,
    required this.arabe,
    required this.traduction,
  });

  factory Extrait.fromJson(Map<String, dynamic> j) => Extrait(
    verset: j['verset'] as String,
    arabe: j['arabe'] as String,
    traduction: j['traduction'] as String,
  );

  final String verset;
  final String arabe;

  /// Avec les notes du traducteur, à la fin. QuranEnc.com interdit de les
  /// enlever : [texte] et [notes] doivent être affichés tous les deux.
  final String traduction;

  int get _finDuTexte => traduction.indexOf('\n\n[');

  String get texte =>
      _finDuTexte < 0 ? traduction : traduction.substring(0, _finDuTexte);

  String? get notes =>
      _finDuTexte < 0 ? null : traduction.substring(_finDuTexte + 2);
}

/// Une question de `assets/Hook.json`, avec sa réponse.
class Hook {
  const Hook({
    required this.id,
    required this.hook,
    required this.hookCourt,
    required this.accroche,
    required this.sourate,
    required this.versets,
    required this.reponse,
    required this.explication,
    this.interpretation,
    required this.extraits,
    required this.source,
  });

  factory Hook.fromJson(Map<String, dynamic> j) => Hook(
    id: j['id'] as int,
    hook: j['hook'] as String,
    hookCourt: j['hook_court'] as String,
    accroche: j['accroche'] as String,
    sourate: j['sourate'] as String,
    versets: j['versets'] as String,
    reponse: j['reponse'] as String,
    explication: j['explication'] as String,
    interpretation: j['interpretation'] as String?,
    extraits: [
      for (final e in j['extraits'] as List)
        Extrait.fromJson(e as Map<String, dynamic>),
    ],
    source: j['source'] as String,
  );

  /// Ne doit jamais changer : l'ordre des questions est enregistré avec lui.
  final int id;
  final String hook;

  /// Version courte pour les petits widgets.
  final String hookCourt;

  /// Petite phrase sous la question, sans donner la réponse.
  final String accroche;
  final String sourate;
  final String versets;
  final String reponse;
  final String explication;

  /// Ce que le tafsir dit de ces versets.
  final String? interpretation;
  final List<Extrait> extraits;
  final String source;

  String get reference => '$sourate · v. ${versets.replaceAll('-', '–')}';
}

Future<List<Hook>> chargerHooks(AssetBundle bundle) async {
  final brut = await bundle.loadString('assets/Hook.json');
  return [
    for (final j in jsonDecode(brut) as List)
      Hook.fromJson(j as Map<String, dynamic>),
  ];
}
