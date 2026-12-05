import 'package:latlong2/latlong.dart';

class Lieu {
  final String id;
  final String nom;
  final LatLng position;

  const Lieu(this.id, this.nom, this.position);
}

// Positions approximatives à vérifier sur le terrain ou sur OpenStreetMap
const List<Lieu> lieuxAbidjan = [
  Lieu('abobo-gare-nord', 'Abobo · gare nord', LatLng(5.4167, -4.0167)),
  Lieu('abobo-avocatier', 'Abobo · Avocatier', LatLng(5.4300, -4.0200)),
  Lieu('anyama', 'Anyama', LatLng(5.4950, -4.0517)),
  Lieu('adjame-gare-routiere', 'Adjamé · gare routière', LatLng(5.3580, -4.0230)),
  Lieu('adjame-liberte', 'Adjamé · Liberté', LatLng(5.3596, -4.0204)),
  Lieu('adjame-renault', 'Adjamé · Renault', LatLng(5.3500, -4.0230)),
  Lieu('plateau', 'Plateau', LatLng(5.3200, -4.0200)),
  Lieu('cocody-deux-plateaux', 'Cocody · Deux-Plateaux', LatLng(5.3772, -3.9944)),
  Lieu('cocody-angre', 'Cocody · Angré', LatLng(5.4030, -3.9840)),
  Lieu('cocody-riviera', 'Cocody · Riviera', LatLng(5.3700, -3.9600)),
  Lieu('yopougon-sicogi', 'Yopougon · Sicogi', LatLng(5.3350, -4.0800)),
  Lieu('yopougon-niangon', 'Yopougon · Niangon', LatLng(5.3270, -4.1100)),
  Lieu('attecoube', 'Attécoubé', LatLng(5.3350, -4.0400)),
  Lieu('treichville', 'Treichville', LatLng(5.2900, -4.0050)),
  Lieu('marcory', 'Marcory', LatLng(5.2900, -3.9800)),
  Lieu('koumassi', 'Koumassi', LatLng(5.2970, -3.9450)),
  Lieu('port-bouet', 'Port-Bouët', LatLng(5.2560, -3.9260)),
  Lieu('bingerville', 'Bingerville', LatLng(5.3550, -3.8870)),
];

Lieu lieuParId(String id) => lieuxAbidjan.firstWhere((l) => l.id == id);

// Enlève les accents et les signes pour comparer ce que l'utilisateur tape
String _normaliser(String texte) {
  const avec = 'àâäéèêëîïôöùûüç';
  const sans = 'aaaeeeeiioouuuc';
  var r = texte.toLowerCase().trim();
  for (var i = 0; i < avec.length; i++) {
    r = r.replaceAll(avec[i], sans[i]);
  }
  return r.replaceAll('·', ' ').replaceAll('-', ' ').replaceAll(RegExp(r'\s+'), ' ');
}

// Suggestions au fur et à mesure de la frappe (fonctionne sans connexion)
List<Lieu> chercherLieux(String saisie, {int max = 6}) {
  final q = _normaliser(saisie);
  if (q.isEmpty) return const [];
  final debuts = <Lieu>[];
  final autres = <Lieu>[];
  for (final lieu in lieuxAbidjan) {
    final nom = _normaliser(lieu.nom);
    if (nom.split(' ').any((mot) => mot.startsWith(q))) {
      debuts.add(lieu);
    } else if (nom.contains(q)) {
      autres.add(lieu);
    }
  }
  return [...debuts, ...autres].take(max).toList();
}

// Arrêt le plus proche d'une position, avec la distance en mètres
(Lieu, double) lieuLePlusProche(LatLng p) {
  const distance = Distance();
  var meilleur = lieuxAbidjan.first;
  var min = double.infinity;
  for (final lieu in lieuxAbidjan) {
    final m = distance.as(LengthUnit.Meter, p, lieu.position);
    if (m < min) {
      min = m;
      meilleur = lieu;
    }
  }
  return (meilleur, min);
}