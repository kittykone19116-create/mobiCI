import 'package:flutter/material.dart';

// Couleurs relevées sur les maquettes J1 (valeurs approchées)
class CouleursMobiCI {
  static const orange = Color(0xFFE06C12);
  static const rouge = Color(0xFFC8372D);
  static const gbaka = Color(0xFF6B3A1E);
  static const woroWoro = Color(0xFF1E9E5A);
  static const busBateau = Color(0xFF2F7BD1);
  static const fond = Color(0xFFE9EDF2);
  static const avertissement = Color(0xFFFFF1C9);
}

final ThemeData themeMobiCI = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: CouleursMobiCI.orange),
  appBarTheme: const AppBarTheme(
    backgroundColor: CouleursMobiCI.orange,
    foregroundColor: Colors.white,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: CouleursMobiCI.orange,
      foregroundColor: Colors.white,
      disabledBackgroundColor: const Color(0xFFA9B1BC),
      disabledForegroundColor: Colors.white,
    ),
  ),
);