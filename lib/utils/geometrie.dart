import 'dart:math';
import 'package:latlong2/latlong.dart';

const _distance = Distance();

// Distance cumulée, en mètres, à chaque point d'une ligne brisée
List<double> _cumul(List<LatLng> pts) {
  final c = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    c.add(c.last + _distance.as(LengthUnit.Meter, pts[i - 1], pts[i]));
  }
  return c;
}

LatLng _interpoler(LatLng a, LatLng b, double t) => LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );

// Point de la ligne le plus proche de p :
// (distance à la ligne en mètres, position le long de la ligne en mètres)
(double, double) projeter(List<LatLng> pts, LatLng p) {
  final cumul = _cumul(pts);
  var meilleureDistance = double.infinity;
  var meilleureAbscisse = 0.0;
  for (var i = 0; i < pts.length - 1; i++) {
    final a = pts[i];
    final b = pts[i + 1];
    final k = cos(a.latitude * pi / 180) * 111320; // mètres par degré de longitude
    final bx = (b.longitude - a.longitude) * k;
    final by = (b.latitude - a.latitude) * 110540;
    final px = (p.longitude - a.longitude) * k;
    final py = (p.latitude - a.latitude) * 110540;
    final carre = bx * bx + by * by;
    final t = carre == 0 ? 0.0 : ((px * bx + py * by) / carre).clamp(0.0, 1.0).toDouble();
    final dx = px - bx * t;
    final dy = py - by * t;
    final dist = sqrt(dx * dx + dy * dy);
    if (dist < meilleureDistance) {
      meilleureDistance = dist;
      meilleureAbscisse = cumul[i] + t * (cumul[i + 1] - cumul[i]);
    }
  }
  return (meilleureDistance, meilleureAbscisse);
}

// Morceau de la ligne situé entre (abscisse - rayon) et (abscisse + rayon)
List<LatLng> extraireTroncon(List<LatLng> pts, double abscisse, double rayonM) {
  final cumul = _cumul(pts);
  final total = cumul.last;
  final debut = max(0.0, abscisse - rayonM);
  final fin = min(total, abscisse + rayonM);

  LatLng pointA(double s) {
    for (var i = 0; i < pts.length - 1; i++) {
      if (s <= cumul[i + 1]) {
        final longueur = cumul[i + 1] - cumul[i];
        final t = longueur == 0 ? 0.0 : (s - cumul[i]) / longueur;
        return _interpoler(pts[i], pts[i + 1], t);
      }
    }
    return pts.last;
  }

  final res = <LatLng>[pointA(debut)];
  for (var i = 0; i < pts.length; i++) {
    if (cumul[i] > debut && cumul[i] < fin) res.add(pts[i]);
  }
  res.add(pointA(fin));
  return res;
}

// Longueur totale d'une ligne brisée, en mètres
double longueur(List<LatLng> pts) => pts.length < 2 ? 0 : _cumul(pts).last;

// Point situé à `abscisse` mètres du début de la ligne
LatLng pointSurLigne(List<LatLng> pts, double abscisse) {
  final cumul = _cumul(pts);
  for (var i = 0; i < pts.length - 1; i++) {
    if (abscisse <= cumul[i + 1]) {
      final l = cumul[i + 1] - cumul[i];
      final t =
          l == 0 ? 0.0 : ((abscisse - cumul[i]) / l).clamp(0.0, 1.0).toDouble();
      return _interpoler(pts[i], pts[i + 1], t);
    }
  }
  return pts.last;
}