import 'lieux_data.dart';

class TrajetFavori {
  final Lieu depart;
  final Lieu destination;

  const TrajetFavori(this.depart, this.destination);
}

final List<TrajetFavori> favoris = [
  TrajetFavori(lieuParId('abobo-gare-nord'), lieuParId('adjame-gare-routiere')),
  TrajetFavori(lieuParId('abobo-gare-nord'), lieuParId('cocody-angre')),
  TrajetFavori(lieuParId('yopougon-sicogi'), lieuParId('plateau')),
];