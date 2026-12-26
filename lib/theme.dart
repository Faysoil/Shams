import 'package:material_ui/material_ui.dart';

const nuit = Color(0xFF2B1B20);
const encre = Color(0xFF2B1B20);
const encreDouce = Color(0xFF6B4A4E);
const cuivre = Color(0xFF94481A);
const lueur = Color(0xFFFFCF98);
const trait = Color(0xFFE6DAD4);

const serif = 'SourceSerif4';
const coran = 'AmiriQuran';

/// Les polices sont variables : la graisse se règle avec [FontVariation].
TextStyle titre(double taille, {Color couleur = encre}) => TextStyle(
  fontFamily: serif,
  fontSize: taille,
  height: 1.15,
  fontWeight: FontWeight.w600,
  fontVariations: const [FontVariation('wght', 600)],
  color: couleur,
);

TextStyle texte(double taille, {Color couleur = encre, bool gras = false}) =>
    TextStyle(
      fontFamily: 'Figtree',
      fontSize: taille,
      height: 1.5,
      fontWeight: gras ? FontWeight.w600 : FontWeight.w400,
      fontVariations: [FontVariation('wght', gras ? 600 : 400)],
      color: couleur,
    );

final themeShams = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFFE08A3E),
    surface: Colors.white,
    onSurface: encre,
  ),
  scaffoldBackgroundColor: Colors.white,
  fontFamily: 'Figtree',
);
