import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'data/lieux_data.dart';
import 'data/lignes_data.dart';
import 'package:flutter/material.dart';
import 'data/signalements_store.dart';
import 'router.dart';
import 'services/connexion_service.dart';
import 'services/voix_service.dart';
import 'services/fond_carte_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
    await envoyerLieux();
    await envoyerLignes();
    await chargerSignalements();
    ecouterSignalements();

  runApp(const MobiCIApp());
}

class MobiCIApp extends StatelessWidget {
  const MobiCIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MobiCI',
      debugShowCheckedModeBanner: false,
      theme: themeMobiCI,
      routerConfig: routeur,
    );
  }
}
Future<void> envoyerLieux() async {
  final base = FirebaseFirestore.instance;
  for (final lieu in lieuxAbidjan) {
    await base.collection('lieux').doc(lieu.id).set({
      'nom': lieu.nom,
      'latitude': lieu.position.latitude,
      'longitude': lieu.position.longitude,
    });
  }
  debugPrint('Lieux envoyes : ${lieuxAbidjan.length}');
}
Future<void> envoyerLignes() async {
  final base = FirebaseFirestore.instance;
  for (var i = 0; i < lignesAbidjan.length; i++) {
    final ligne = lignesAbidjan[i];
    await base.collection('lignes').doc('ligne-${i + 1}').set({
      'nom': ligne.nom,
      'mode': ligne.mode.name,
      'arrets': ligne.arrets,
      'tarif': ligne.tarifFcfa,
    });
  }
  debugPrint('Lignes envoyees : ${lignesAbidjan.length}');
}