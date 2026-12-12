# MobiCI

Application mobile (Flutter) qui aide à se déplacer à Abidjan en gbaka, wôrô-wôrô
et bateau-bus : recherche d'itinéraire, trajet sur la carte, signalement des
perturbations, suivi GPS, utilisation hors connexion.

## Fonctions
- Carte d'Abidjan avec la position de l'utilisateur
- Recherche avec suggestions de lieux, départ rempli par la position
- Itinéraires filtrables par mode, durée et tarif estimés
- Signalements colorés selon leur type, avec photos et légende
- Suivi du trajet avec le GPS, alertes à l'approche d'un signalement
- Favoris, bandeau hors-ligne avec date des données, lecture vocale

## Lancer l'application
    flutter pub get
    flutter run -d <identifiant-du-telephone>

## Données
- Lignes, arrêts et tarifs : estimations de départ, à vérifier sur le terrain.
- Fond de carte : © OpenStreetMap contributors (données routières enregistrées
  dans `assets/abidjan.geojson`, carte en ligne quand il y a du réseau).
- Les signalements sont enregistrés sur le téléphone ; l'envoi au serveur est
  simulé en attendant l'API.

## Documents
La fiche projet est dans `docs/J1_fiche_projet.docx`.