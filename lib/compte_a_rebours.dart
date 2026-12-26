import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// « Prochaine question dans 2 h 15 », mis à jour chaque minute.
class CompteARebours extends StatefulWidget {
  const CompteARebours(this.prochaine, this.maintenant, {super.key});

  final DateTime prochaine;
  final DateTime Function() maintenant;

  @override
  State<CompteARebours> createState() => _CompteAReboursState();
}

class _CompteAReboursState extends State<CompteARebours> {
  Timer? _minuteur;

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reste = widget.prochaine.difference(widget.maintenant());
    // Arrondi à la minute du dessus : jamais « dans 0 min ».
    final minutes = max(1, (reste.inMilliseconds / 60000).ceil());
    _minuteur?.cancel();
    if (minutes > 1) {
      _minuteur = Timer(
        reste - Duration(minutes: minutes - 1),
        () => setState(() {}),
      );
    }
    return Text(
      'Prochaine question dans ${dureeCourte(minutes)}',
      style: texte(15, couleur: const Color(0xFFDCCFC9), gras: true),
    );
  }
}

/// « 45 min », « 2 h » ou « 2 h 05 ».
String dureeCourte(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h ${'$m'.padLeft(2, '0')}';
}
