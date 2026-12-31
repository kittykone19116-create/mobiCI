import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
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
  FirebaseFirestore.instance.collection('tests').add({
    'message': 'MobiCI est connecte',
    'date': FieldValue.serverTimestamp(),
  });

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