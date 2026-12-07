import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConnexionService {
  ConnexionService._();

  static const _cle = 'derniere_mise_a_jour';

  // Vrai quand le téléphone est connecté à un réseau
  static final ValueNotifier<bool> enLigne = ValueNotifier<bool>(true);

  // Dernière fois où le téléphone était connecté (date des données)
  static final ValueNotifier<DateTime?> derniereMiseAJour =
      ValueNotifier<DateTime?>(null);

  static StreamSubscription<List<ConnectivityResult>>? _abonnement;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final enregistre = prefs.getInt(_cle);
    if (enregistre != null) {
      derniereMiseAJour.value =
          DateTime.fromMillisecondsSinceEpoch(enregistre);
    }
    final connectivite = Connectivity();
    await _appliquer(await connectivite.checkConnectivity());
    _abonnement = connectivite.onConnectivityChanged.listen(_appliquer);
  }

  static Future<void> _appliquer(List<ConnectivityResult> resultats) async {
    final connecte = resultats.any((r) => r != ConnectivityResult.none);
    enLigne.value = connecte;
    if (connecte) {
      final maintenant = DateTime.now();
      derniereMiseAJour.value = maintenant;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_cle, maintenant.millisecondsSinceEpoch);
    }
  }

  static Future<void> arreter() async => _abonnement?.cancel();

  // 08/11/2026 à 18:30
  static String formater(DateTime d) {
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(d.day)}/${deux(d.month)}/${d.year} à '
        '${deux(d.hour)}:${deux(d.minute)}';
  }
}