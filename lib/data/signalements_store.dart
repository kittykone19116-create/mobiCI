import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/signalement.dart';
import '../services/connexion_service.dart';
import '../utils/geometrie.dart';

const _cle = 'signalements_v1';

Signalement _exemple(
  String id,
  TypeSignalement type,
  double lat,
  double lng,
  String lieu,
  int minutes,
) {
  return Signalement(
    id: id,
    type: type,
    position: LatLng(lat, lng),
    lieu: lieu,
    date: DateTime.now().subtract(Duration(minutes: minutes)),
  );
}

// Liste partagée par tous les écrans ; elle grandit quand on signale.
// Les 5 premiers sont des exemples placés sur les lignes, pour la démo.
final ValueNotifier<List<Signalement>> signalements =
    ValueNotifier<List<Signalement>>([
  _exemple('s1', TypeSignalement.embouteillage, 5.395, -4.020,
      'Abobo · gare nord', 25),
  _exemple('s2', TypeSignalement.inondation, 5.335, -4.060,
      'Yopougon · route de Sicogi', 60),
  _exemple('s3', TypeSignalement.changementArret, 5.368, -4.008,
      'Adjamé · Liberté', 120),
  _exemple('s4', TypeSignalement.autre, 5.305, -4.0125,
      'Plateau · gare lagunaire', 15),
  _exemple('s5', TypeSignalement.embouteillage, 5.335, -4.0215,
      'Adjamé · Renault', 40),
]);

Future<void> _ecrire() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    _cle,
    jsonEncode([for (final s in signalements.value) s.toJson()]),
  );
}

// À appeler au démarrage : relit les signalements gardés sur le téléphone
Future<void> chargerSignalements() async {
  final prefs = await SharedPreferences.getInstance();
  final brut = prefs.getString(_cle);
  if (brut != null) {
    try {
      signalements.value = [
        for (final e in jsonDecode(brut) as List)
          Signalement.fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      // données illisibles : on garde les exemples
    }
  } else {
    await _ecrire();
  }
  // À chaque changement de la liste, on la réécrit sur le téléphone
  signalements.addListener(() {
    _ecrire();
  });
}

// Copie les photos dans le dossier de l'appli pour qu'elles restent
Future<List<String>> _conserverPhotos(List<String> chemins) async {
  if (chemins.isEmpty) return const [];
  try {
    final dossier = await getApplicationDocumentsDirectory();
    final res = <String>[];
    for (final chemin in chemins) {
      final nom =
          '${DateTime.now().microsecondsSinceEpoch}_${chemin.split('/').last}';
      final copie = await File(chemin).copy('${dossier.path}/$nom');
      res.add(copie.path);
    }
    return res;
  } catch (_) {
    return chemins;
  }
}

// Tant qu'il n'y a pas de serveur, l'envoi est simulé.
// Séance 6 : cet appel sera remplacé par une requête vers l'API REST.
Future<bool> _envoyerAuServeur(Signalement s) async {
  try {
    final donnees = s.toJson();
    donnees['photos'] = <String>[]; // les photos restent sur le téléphone
    donnees['statut'] = StatutEnvoi.envoye.name;
    await FirebaseFirestore.instance
        .collection('signalements')
        .doc(s.id)
        .set(donnees)
        .timeout(const Duration(seconds: 10));
    return true;
  } catch (e) {
    debugPrint('Envoi impossible : $e');
    return false;
  }
}

bool _synchroEnCours = false;

// Envoie les signalements restés « en attente » dès qu'il y a du réseau
Future<void> synchroniserSignalements() async {
  if (_synchroEnCours) return;
  _synchroEnCours = true;
  try {
    final enAttente = signalements.value
        .where((s) => s.statut == StatutEnvoi.enAttente)
        .toList();
    for (final s in enAttente) {
      if (!ConnexionService.enLigne.value) break;
      if (await _envoyerAuServeur(s)) {
        signalements.value = [
          for (final x in signalements.value)
            x.id == s.id ? x.avecStatut(StatutEnvoi.envoye) : x,
        ];
      }
    }
  } finally {
    _synchroEnCours = false;
  }
}

// Enregistre un nouveau signalement : visible tout de suite sur la carte,
// envoyé aussitôt s'il y a du réseau, sinon mis en attente
Future<Signalement> enregistrerSignalement({
  required TypeSignalement type,
  required LatLng position,
  required String lieu,
  String commentaire = '',
  List<String> photos = const [],
}) async {
  final conservees = await _conserverPhotos(photos);
  var s = Signalement(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    type: type,
    position: position,
    lieu: lieu,
    date: DateTime.now(),
    commentaire: commentaire,
    photos: conservees,
    statut: StatutEnvoi.enAttente,
  );
  signalements.value = [...signalements.value, s];
  if (ConnexionService.enLigne.value) {
    await synchroniserSignalements();
    s = signalements.value.firstWhere((x) => x.id == s.id, orElse: () => s);
  }
  return s;
}

// Un signalement placé sur un trajet, avec le morceau à colorer
class SignalementSurTrajet {
  final Signalement signalement;
  final List<LatLng> troncon;

  const SignalementSurTrajet(this.signalement, this.troncon);
}

// Signalements situés à moins de `seuilM` mètres du trajet
List<SignalementSurTrajet> signalementsSurTrajet(
  List<LatLng> trace,
  List<Signalement> tous, {
  double seuilM = 600,
  double rayonM = 450,
}) {
  final res = <SignalementSurTrajet>[];
  if (trace.length < 2) return res;
  for (final s in tous) {
    final (distance, abscisse) = projeter(trace, s.position);
    if (distance <= seuilM) {
      res.add(SignalementSurTrajet(s, extraireTroncon(trace, abscisse, rayonM)));
    }
  }
  return res;
}
void ecouterSignalements() {
  FirebaseFirestore.instance.collection('signalements').snapshots().listen((
    reponse,
  ) {
    final connus = {for (final s in signalements.value) s.id};
    final nouveaux = [
      for (final doc in reponse.docs)
        if (!connus.contains(doc.id))
          Signalement.fromJson(doc.data()).avecStatut(StatutEnvoi.envoye),
    ];
    if (nouveaux.isNotEmpty) {
      signalements.value = [...signalements.value, ...nouveaux];
    }
  });
}