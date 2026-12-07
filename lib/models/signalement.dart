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

// « En attente » tant que le signalement n'a pas pu être envoyé (pas de réseau)
enum StatutEnvoi { enAttente, envoye }

class Signalement {
  final String id;
  final TypeSignalement type;
  final LatLng position;
  final String lieu;
  final DateTime date;
  final String commentaire;
  final List<String> photos; // chemins des photos prises
  final StatutEnvoi statut;

  const Signalement({
    required this.id,
    required this.type,
    required this.position,
    required this.lieu,
    required this.date,
    this.commentaire = '',
    this.photos = const [],
    this.statut = StatutEnvoi.envoye,
  });

  Signalement avecStatut(StatutEnvoi nouveau) => Signalement(
        id: id,
        type: type,
        position: position,
        lieu: lieu,
        date: date,
        commentaire: commentaire,
        photos: photos,
        statut: nouveau,
      );

  // Pour l'enregistrer sur le téléphone
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'lat': position.latitude,
        'lng': position.longitude,
        'lieu': lieu,
        'date': date.millisecondsSinceEpoch,
        'commentaire': commentaire,
        'photos': photos,
        'statut': statut.name,
      };

  factory Signalement.fromJson(Map<String, dynamic> j) => Signalement(
        id: j['id'] as String,
        type: TypeSignalement.values.byName(j['type'] as String),
        position: LatLng(
          (j['lat'] as num).toDouble(),
          (j['lng'] as num).toDouble(),
        ),
        lieu: j['lieu'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        commentaire: j['commentaire'] as String? ?? '',
        photos: List<String>.from(j['photos'] as List? ?? const []),
        statut: StatutEnvoi.values.byName(j['statut'] as String),
      );
}