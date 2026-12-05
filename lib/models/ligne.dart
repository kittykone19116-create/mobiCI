import 'package:flutter/material.dart';
import '../theme.dart';

enum ModeTransport {
  gbaka('Gbaka', Icons.directions_bus, CouleursMobiCI.gbaka, 18),
  woroWoro('Wôrô-wôrô', Icons.local_taxi, CouleursMobiCI.woroWoro, 22),
  busBateau('Bateau-bus', Icons.directions_boat, CouleursMobiCI.busBateau, 20);

  const ModeTransport(this.libelle, this.icone, this.couleur, this.vitesseKmH);

  final String libelle;
  final IconData icone;
  final Color couleur;
  final double vitesseKmH; // vitesse moyenne supposée (estimation)
}

class Ligne {
  final String nom;
  final ModeTransport mode;
  final List<String> arrets; // identifiants de lieux, dans l'ordre du parcours
  final int? tarifFcfa; // null = tarif inconnu

  const Ligne(this.nom, this.mode, this.arrets, {this.tarifFcfa});
}