import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum ResultatPosition {
  ok,
  serviceDesactive,
  refusee,
  refuseeDefinitivement,
  indisponible,
}

class PositionService {
  // Demande la permission si besoin, puis renvoie la position du téléphone
  static Future<(LatLng?, ResultatPosition)> positionActuelle() async {
    final actif = await Geolocator.isLocationServiceEnabled();
    if (!actif) return (null, ResultatPosition.serviceDesactive);

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return (null, ResultatPosition.refusee);
    }
    if (permission == LocationPermission.deniedForever) {
      return (null, ResultatPosition.refuseeDefinitivement);
    }

    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (LatLng(p.latitude, p.longitude), ResultatPosition.ok);
    } catch (_) {
      final derniere = await Geolocator.getLastKnownPosition();
      if (derniere != null) {
        return (
          LatLng(derniere.latitude, derniere.longitude),
          ResultatPosition.ok,
        );
      }
      return (null, ResultatPosition.indisponible);
    }
  }

  static String message(ResultatPosition r) => switch (r) {
        ResultatPosition.ok => '',
        ResultatPosition.serviceDesactive =>
          'Activez la localisation du téléphone.',
        ResultatPosition.refusee =>
          'Autorisez la localisation pour utiliser votre position.',
        ResultatPosition.refuseeDefinitivement =>
          'Localisation refusée : autorisez-la dans les réglages de l’application.',
        ResultatPosition.indisponible => 'Position introuvable pour le moment.',
      };
}