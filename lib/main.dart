import 'package:flutter/material.dart';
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
      home: Scaffold(
        appBar: AppBar(title: const Text('MobiCI')),
        body: const Center(child: Text('Projet prêt')),
      ),
    );
  }
}