import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VoixService {
  VoixService._();

  static final FlutterTts _tts = FlutterTts();
  static final ValueNotifier<bool> active = ValueNotifier<bool>(false);
  static bool _pret = false;
  static bool voixFrancaiseDisponible = true;

  // À appeler une seule fois au démarrage de l'appli
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    active.value = prefs.getBool('voix_active') ?? false;
    try {
      final r = await _tts.setLanguage('fr-FR');
      voixFrancaiseDisponible = r == 1;
      await _tts.setSpeechRate(0.45);
      _pret = true;
    } catch (_) {
      _pret = false;
      voixFrancaiseDisponible = false;
    }
  }

  // Active ou coupe la voix, et garde le choix sur le téléphone
  static Future<void> basculer() async {
    active.value = !active.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voix_active', active.value);
    if (active.value) {
      await parler('Lecture vocale activée');
    } else {
      await _tts.stop();
    }
  }

  // Lit le texte à haute voix si la voix est activée
  static Future<void> parler(String texte) async {
    if (!active.value || !_pret) return;
    final propre = texte.replaceAll('·', ',').replaceAll('→', 'vers').trim();
    if (propre.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(propre);
    } catch (_) {}
  }

  static Future<void> arreter() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}