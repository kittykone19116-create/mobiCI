import 'package:latlong2/latlong.dart';
import '../models/itineraire.dart';
import '../models/ligne.dart';
import 'lieux_data.dart';
import 'lignes_data.dart';

const _distance = Distance();
const _attenteMinutes = 5; // attente estimée à chaque montée
const _facteurRoute = 1.3; // la route est plus longue que la ligne droite

// Cherche les itinéraires entre deux lieux, avec les lignes enregistrées
// (fonctionne sans connexion). `mode` limite la recherche à un seul mode.
List<Itineraire> chercherItineraires(
  Lieu depart,
  Lieu arrivee, {
  ModeTransport? mode,
  int maxCorrespondances = 2,
}) {
  final lignes = [
    for (final l in lignesAbidjan)
      if (mode == null || l.mode == mode) l,
  ];
  final resultats = <Itineraire>[];

  void explorer(Lieu actuel, List<Segment> segments, Set<String> lieuxVus) {
    for (final ligne in lignes) {
      if (segments.any((s) => s.ligne == ligne)) continue;
      final i = ligne.arrets.indexOf(actuel.id);
      if (i < 0) continue;
      for (var j = 0; j < ligne.arrets.length; j++) {
        if (j == i) continue;
        var ids = ligne.arrets.sublist(i < j ? i : j, (i < j ? j : i) + 1);
        if (j < i) ids = ids.reversed.toList();
        // On ne dépasse pas l'arrivée en restant sur la même ligne
        if (ids.take(ids.length - 1).any((id) => id == arrivee.id)) continue;

        final arrets = [for (final id in ids) lieuParId(id)];
        final suite = [...segments, Segment(ligne, arrets)];
        final bout = arrets.last;
        if (bout.id == arrivee.id) {
          resultats.add(_construire(suite));
        } else if (suite.length <= maxCorrespondances &&
            !lieuxVus.contains(bout.id)) {
          explorer(bout, suite, {...lieuxVus, bout.id});
        }
      }
    }
  }

  explorer(depart, const [], {depart.id});

  // Pour une même suite de lignes, on garde le trajet le plus rapide
  final meilleurs = <String, Itineraire>{};
  for (final it in resultats) {
    final cle = it.segments.map((s) => s.ligne.nom).join('>');
    final existant = meilleurs[cle];
    if (existant == null || it.dureeMinutes < existant.dureeMinutes) {
      meilleurs[cle] = it;
    }
  }
  final liste = meilleurs.values.toList()
    ..sort((a, b) => a.dureeMinutes.compareTo(b.dureeMinutes));
  return liste.take(5).toList();
}

Itineraire _construire(List<Segment> segments) {
  var minutes = 0.0;
  var km = 0.0;
  int? tarif = 0;
  for (final s in segments) {
    var metres = 0.0;
    for (var k = 0; k < s.arrets.length - 1; k++) {
      metres += _distance.as(
        LengthUnit.Meter,
        s.arrets[k].position,
        s.arrets[k + 1].position,
      );
    }
    final kmSegment = metres / 1000 * _facteurRoute;
    km += kmSegment;
    minutes += kmSegment / s.ligne.mode.vitesseKmH * 60 + _attenteMinutes;
    if (tarif != null) {
      tarif = s.ligne.tarifFcfa == null ? null : tarif + s.ligne.tarifFcfa!;
    }
  }
  return Itineraire(
    segments: segments,
    dureeMinutes: minutes.round(),
    tarifFcfa: tarif,
    distanceKm: km,
  );
}