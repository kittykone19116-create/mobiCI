import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

// Données lues dans le fichier de la carte
class _LigneBrute {
  final int rang; // 0 = grands axes, 1 = axes, 2 = rues, 9 = côte
  final List<LatLng> points;

  const _LigneBrute(this.rang, this.points);
}

class _SurfaceBrute {
  final List<LatLng> contour;
  final List<List<LatLng>> trous;

  const _SurfaceBrute(this.contour, this.trous);
}

class _DonneesBrutes {
  final List<_LigneBrute> lignes;
  final List<_SurfaceBrute> eaux;

  const _DonneesBrutes(this.lignes, this.eaux);
}

int? _rang(String? route) => switch (route) {
      'motorway' || 'trunk' || 'primary' => 0,
      'secondary' => 1,
      'tertiary' => 2,
      _ => null,
    };

List<LatLng> _points(List<dynamic> coordonnees) => [
      for (final c in coordonnees)
        LatLng(
          ((c as List<dynamic>)[1] as num).toDouble(),
          (c[0] as num).toDouble(),
        ),
    ];

// Lit le fichier GeoJSON (exécuté à part pour ne pas figer l'écran)
_DonneesBrutes _analyser(String brut) {
  final racine = jsonDecode(brut) as Map<String, dynamic>;
  final lignes = <_LigneBrute>[];
  final eaux = <_SurfaceBrute>[];

  for (final f in racine['features'] as List<dynamic>) {
    final feature = f as Map<String, dynamic>;
    final geometrie = feature['geometry'] as Map<String, dynamic>?;
    if (geometrie == null) continue;
    final props = (feature['properties'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final type = geometrie['type'] as String?;
    final coordonnees = geometrie['coordinates'];
    final rang = _rang(props['highway'] as String?);
    final cote = props['natural'] == 'coastline';
    final eau = props['natural'] == 'water';

    if (type == 'LineString' && (rang != null || cote)) {
      lignes.add(
        _LigneBrute(cote ? 9 : rang!, _points(coordonnees as List<dynamic>)),
      );
    } else if ((type == 'Polygon' || type == 'MultiPolygon') && eau) {
      final polygones = type == 'Polygon'
          ? <dynamic>[coordonnees]
          : coordonnees as List<dynamic>;
      for (final polygone in polygones) {
        final anneaux = polygone as List<dynamic>;
        if (anneaux.isEmpty) continue;
        eaux.add(
          _SurfaceBrute(
            _points(anneaux.first as List<dynamic>),
            [
              for (final a in anneaux.skip(1)) _points(a as List<dynamic>),
            ],
          ),
        );
      }
    }
  }
  return _DonneesBrutes(lignes, eaux);
}

class FondCarteService {
  FondCarteService._();

  static bool disponible = false;
  static List<Polyline> _grandes = const [];
  static List<Polyline> _axes = const [];
  static List<Polyline> _rues = const [];
  static List<Polyline> _cote = const [];
  static List<Polygon> _eaux = const [];

  // À appeler une fois au démarrage. Sans fichier, l'appli fonctionne quand même.
  static Future<void> charger() async {
    try {
      final brut = await rootBundle.loadString('assets/abidjan.geojson');
      final donnees = await compute(_analyser, brut);

      List<Polyline> construire(
        int rang,
        double largeur,
        Color couleur,
        Color bord,
        double largeurBord,
      ) =>
          [
            for (final l in donnees.lignes.where((l) => l.rang == rang))
              Polyline(
                points: l.points,
                strokeWidth: largeur,
                color: couleur,
                borderStrokeWidth: largeurBord,
                borderColor: bord,
              ),
          ];

      _grandes = construire(
        0, 5, const Color(0xFFFFE08A), const Color(0xFFE0B040), 1,
      );
      _axes = construire(
        1, 4, Colors.white, const Color(0xFFD8D4C8), 1,
      );
      _rues = construire(
        2, 2.5, Colors.white, const Color(0xFFD8D4C8), 0.8,
      );
      _cote = construire(
        9, 3, const Color(0xFF8CC4EA), const Color(0x008CC4EA), 0,
      );
      _eaux = [
        for (final s in donnees.eaux)
          Polygon(
            points: s.contour,
            holePointsList: s.trous.isEmpty ? null : s.trous,
            color: const Color(0xFFBFDDF2),
          ),
      ];
      disponible = donnees.lignes.isNotEmpty || donnees.eaux.isNotEmpty;
    } catch (_) {
      disponible = false;
    }
  }

  // Les couches à dessiner ; les petites rues n'apparaissent qu'en zoomant
  static List<Widget> couches(double zoom) {
    if (!disponible) return const [];
    return [
      if (_eaux.isNotEmpty) PolygonLayer(polygons: _eaux),
      if (_cote.isNotEmpty) PolylineLayer(polylines: _cote),
      if (zoom >= 13 && _rues.isNotEmpty) PolylineLayer(polylines: _rues),
      if (zoom >= 11.5 && _axes.isNotEmpty) PolylineLayer(polylines: _axes),
      if (_grandes.isNotEmpty) PolylineLayer(polylines: _grandes),
    ];
  }
}