import 'package:latlong2/latlong.dart';
import '../data/lieux_data.dart';
import 'ligne.dart';

// Un tronçon : on monte sur une ligne, on descend plus loin
class Segment {
  final Ligne ligne;
  final List<Lieu> arrets; // de la montée à la descente, inclus

  const Segment(this.ligne, this.arrets);

  Lieu get monter => arrets.first;
  Lieu get descendre => arrets.last;
  List<LatLng> get trace => [for (final a in arrets) a.position];
}

class Itineraire {
  final List<Segment> segments;
  final int dureeMinutes;
  final int? tarifFcfa; // null = estimation indisponible
  final double distanceKm;

  const Itineraire({
    required this.segments,
    required this.dureeMinutes,
    required this.tarifFcfa,
    required this.distanceKm,
  });

  int get correspondances => segments.length - 1;

  List<LatLng> get trace => [for (final s in segments) ...s.trace];

  String get resume {
    if (segments.length == 1) {
      final s = segments.first;
      return '${s.ligne.mode.libelle} · ${s.ligne.nom}';
    }
    return segments.map((s) => s.ligne.mode.libelle).join(' puis ');
  }
}