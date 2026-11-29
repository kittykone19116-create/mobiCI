import 'package:flutter/material.dart';
import 'pages/resultats_itineraire_page.dart';
import 'theme.dart';

void main() {
  runApp(const MobiCIApp());
}

class MobiCIApp extends StatelessWidget {
  const MobiCIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MobiCI',
      debugShowCheckedModeBanner: false,
      theme: themeMobiCI,
            home: const ResultatsItinerairePage(etat: EtatResultats.normal),
    );
  }
}