import 'package:flutter/material.dart';
import 'data/signalements_store.dart';
import 'router.dart';
import 'services/connexion_service.dart';
import 'services/voix_service.dart';
import 'services/fond_carte_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VoixService.init();
  await chargerSignalements();
  await ConnexionService.init();
  await FondCarteService.charger();

  // Au retour du réseau, les signalements en attente partent automatiquement
  ConnexionService.enLigne.addListener(() {
    if (ConnexionService.enLigne.value) synchroniserSignalements();
  });
  if (ConnexionService.enLigne.value) synchroniserSignalements();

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