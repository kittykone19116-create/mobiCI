import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../models/signalement.dart';
import '../utils/geometrie.dart';

Signalement _exemple(
  String id,
  TypeSignalement type,
  double lat,
  double lng,
  String lieu,
  int minutes,
) {
  return Signalement(
    id: id,
    type: type,
    position: LatLng(lat, lng),
    lieu: lieu,
    date: DateTime.now().subtract(Duration(minutes: minutes)),
  );
}

// Liste partagée par tous les écrans ; elle grandit quand on signale
final ValueNotifier<List<Signalement>> signalements =
    ValueNotifier<List<Signalement>>([
  _exemple('s1', TypeSignalement.embouteillage, 5.395, -4.020,
      'Abobo · gare nord', 25),
  _exemple('s2', TypeSignalement.inondation, 5.335, -4.060,
      'Yopougon · route de Sicogi', 60),
  _exemple('s3', TypeSignalement.changementArret, 5.368, -4.008,
      'Adjamé · Liberté', 120),
  _exemple('s4', TypeSignalement.autre, 5.305, -4.0125,
      'Plateau · gare lagunaire', 15),
  _exemple('s5', TypeSignalement.embouteillage, 5.335, -4.0215,
      'Adjamé · Renault', 40),
]);

void ajouterSignalement(Signalement s) {
  signalements.value = [...signalements.value, s];
}

// Un signalement placé sur un trajet, avec le morceau à colorer
class SignalementSurTrajet {
  final Signalement signalement;
  final List<LatLng> troncon;

  const SignalementSurTrajet(this.signalement, this.troncon);
}

// Signalements situés à moins de `seuilM` mètres du trajet
List<SignalementSurTrajet> signalementsSurTrajet(
  List<LatLng> trace,
  List<Signalement> tous, {
  double seuilM = 600,
  double rayonM = 450,
}) {
  final res = <SignalementSurTrajet>[];
  if (trace.length < 2) return res;
  for (final s in tous) {
    final (distance, abscisse) = projeter(trace, s.position);
    if (distance <= seuilM) {
      res.add(SignalementSurTrajet(s, extraireTroncon(trace, abscisse, rayonM)));
    }
  }
  return res;
}