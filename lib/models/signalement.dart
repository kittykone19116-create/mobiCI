import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

// Chaque type a sa couleur : c'est la légende de la carte
enum TypeSignalement {
  embouteillage('Embouteillage', Icons.traffic, Color(0xFFD62828)),
  inondation('Inondation', Icons.water, Color(0xFF027DFD)),
  changementArret('Changement d’arrêt', Icons.edit_location_alt, Color(0xFFF77F00)),
  autre('Autre perturbation', Icons.report_problem, Color(0xFF8E44AD));

  const TypeSignalement(this.libelle, this.icone, this.couleur);

  final String libelle;
  final IconData icone;
  final Color couleur;
}

class Signalement {
  final String id;
  final TypeSignalement type;
  final LatLng position;
  final String lieu;
  final DateTime date;
  final String commentaire;
  final List<String> photos; // chemins des photos prises

  const Signalement({
    required this.id,
    required this.type,
    required this.position,
    required this.lieu,
    required this.date,
    this.commentaire = '',
    this.photos = const [],
  });
}