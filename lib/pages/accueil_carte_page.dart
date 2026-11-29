import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';
import '../theme.dart';

// Les 6 états dessinés sur la maquette 1 de la fiche J1
enum EtatAccueil {
  normal,
  chargement,
  erreurPosition,
  pasDeConnexion,
  horsLigne,
  carteVide,
}

class AccueilCartePage extends StatefulWidget {
  const AccueilCartePage({super.key, this.etat = EtatAccueil.normal});

  final EtatAccueil etat;

  @override
  State<AccueilCartePage> createState() => _AccueilCartePageState();
}

class _AccueilCartePageState extends State<AccueilCartePage> {
  @override
  void initState() {
    super.initState();
    if (widget.etat == EtatAccueil.pasDeConnexion) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _afficherDialogue();
      });
    }
  }

  void _afficherDialogue() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pas de connexion internet'),
        content: const Text(
          'Passez en mode hors-ligne : les données enregistrées sur le '
          'téléphone restent disponibles.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  Future<void> _ouvrirSignalement() async {
    final type = await context.push<String>('/signaler');
    if (type == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Signalement « $type » envoyé')),
    );
  }
  @override
  Widget build(BuildContext context) {
    final etat = widget.etat;
    return Scaffold(
      appBar: AppBar(title: const Text('MobiCI')),
      body: Column(
        children: [
          if (etat == EtatAccueil.horsLigne) const _BandeauHorsLigne(),
                    Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              readOnly: true,
              onTap: () => context.push('/recherche'),
              decoration: const InputDecoration(
                hintText: 'Où allez-vous ?',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const _Filtres(),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _zoneCarte(etat),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _ouvrirSignalement,
                style: FilledButton.styleFrom(
                  backgroundColor: CouleursMobiCI.rouge,
                ),
                icon: const Icon(Icons.add),
                label: const Text('Signaler'),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: CouleursMobiCI.orange,
        onTap: (_) {},
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Carte'),
          BottomNavigationBarItem(icon: Icon(Icons.route), label: 'Trajets'),
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Favoris'),
        ],
      ),
    );
  }

  Widget _zoneCarte(EtatAccueil etat) {
    switch (etat) {
      case EtatAccueil.chargement:
        return Container(
          decoration: BoxDecoration(
            color: CouleursMobiCI.fond,
            border: Border.all(color: Colors.black26),
          ),
          child: const Center(
            child: Text(
              'Chargement de la carte…',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
        );
      case EtatAccueil.erreurPosition:
        return _Message(
          icone: Icons.error_outline,
          couleurIcone: CouleursMobiCI.rouge,
          titre: 'Position introuvable',
          texte: 'Activez la localisation du téléphone pour voir les lignes '
              'autour de vous.',
          bouton: 'Activer la localisation',
        );
      case EtatAccueil.carteVide:
        return _Message(
          icone: Icons.block,
          couleurIcone: Colors.black26,
          titre: 'Aucune ligne pour cette zone',
          texte: 'Les données de cette zone ne sont pas encore disponibles.',
          bouton: 'Actualiser',
        );
      case EtatAccueil.normal:
      case EtatAccueil.pasDeConnexion:
      case EtatAccueil.horsLigne:
        return const _Carte();
    }
  }
}

class _BandeauHorsLigne extends StatelessWidget {
  const _BandeauHorsLigne();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(10),
      color: CouleursMobiCI.avertissement,
      child: const Text(
        'Hors-ligne · données du 08/11/2026 à 18:30',
        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7A5A00)),
      ),
    );
  }
}

class _Filtres extends StatelessWidget {
  const _Filtres();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _Pastille(texte: 'Gbaka', selectionnee: true),
          SizedBox(width: 8),
          _Pastille(texte: 'Wôrô-wôrô'),
          SizedBox(width: 8),
          _Pastille(texte: 'Bateau-bus'),
        ],
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille({required this.texte, this.selectionnee = false});

  final String texte;
  final bool selectionnee;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: selectionnee ? CouleursMobiCI.orange : CouleursMobiCI.fond,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selectionnee ? CouleursMobiCI.orange : Colors.black54,
        ),
      ),
      child: Text(
        texte,
        style: TextStyle(
          fontSize: 13,
          color: selectionnee ? Colors.white : Colors.black87,
        ),
      ),
    );
  }
}

// Message centré (erreur de position, carte vide)
class _Message extends StatelessWidget {
  const _Message({
    required this.icone,
    required this.couleurIcone,
    required this.titre,
    required this.texte,
    required this.bouton,
  });

  final IconData icone;
  final Color couleurIcone;
  final String titre;
  final String texte;
  final String bouton;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CouleursMobiCI.fond,
        border: Border.all(color: Colors.black26),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icone, size: 56, color: couleurIcone),
          const SizedBox(height: 12),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(texte, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: () {}, child: Text(bouton)),
        ],
      ),
    );
  }
}

// Vraie carte d'Abidjan (OpenStreetMap) avec lignes, arrêts et signalement
class _Carte extends StatelessWidget {
  const _Carte();

  // Positions réelles approximatives ; les lignes sont illustratives
  static const _abobo = LatLng(5.4167, -4.0167);
  static const _adjame = LatLng(5.3556, -4.0242);
  static const _cocody = LatLng(5.4000, -3.9830);
  static const _plateau = LatLng(5.3225, -4.0155);
  static const _treichville = LatLng(5.2940, -4.0070);
  static const _koumassi = LatLng(5.2970, -3.9700);
  static const _embouteillage = LatLng(5.3860, -4.0210);
  static const _maPosition = LatLng(5.3950, -4.0350);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(5.3600, -4.0050),
              initialZoom: 11.5,
              minZoom: 9,
              maxZoom: 18,
              interactionOptions: InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.mobici',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: const [_abobo, _adjame, _plateau],
                    strokeWidth: 5,
                    color: CouleursMobiCI.gbaka,
                    borderStrokeWidth: 2,
                    borderColor: Colors.white,
                  ),
                  Polyline(
                    points: const [_adjame, LatLng(5.3800, -4.0000), _cocody],
                    strokeWidth: 5,
                    color: CouleursMobiCI.woroWoro,
                    borderStrokeWidth: 2,
                    borderColor: Colors.white,
                  ),
                  Polyline(
                    points: const [_plateau, _treichville, _koumassi],
                    strokeWidth: 5,
                    color: CouleursMobiCI.busBateau,
                    borderStrokeWidth: 2,
                    borderColor: Colors.white,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  _arret(_abobo, 'Abobo', CouleursMobiCI.gbaka),
                  _arret(_adjame, 'Adjamé', Colors.black87),
                  _arret(_cocody, 'Cocody', CouleursMobiCI.woroWoro),
                  _arret(_plateau, 'Plateau', CouleursMobiCI.busBateau),
                  _arret(_treichville, 'Treichville', CouleursMobiCI.busBateau),
                  Marker(
                    point: _embouteillage,
                    width: 30,
                    height: 30,
                    child: Container(
                      decoration: BoxDecoration(
                        color: CouleursMobiCI.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Center(
                        child: Text(
                          '!',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Marker(
                    point: _maPosition,
                    width: 36,
                    height: 36,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0x402F7BD1),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: CouleursMobiCI.busBateau,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          // Étiquette de signalement (maquette)
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: CouleursMobiCI.avertissement,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: CouleursMobiCI.orange),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: CouleursMobiCI.orange,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Embouteillage',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          // Bouton « ma position »
          Positioned(
            bottom: 28,
            left: 12,
            child: Material(
              color: Colors.white,
              elevation: 3,
              shape: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.my_location,
                  size: 20,
                  color: CouleursMobiCI.busBateau,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Un arrêt : un rond blanc cerclé de la couleur de la ligne, et son nom
  static Marker _arret(LatLng point, String nom, Color couleur) {
    return Marker(
      point: point,
      width: 90,
      height: 44,
      child: Column(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: couleur, width: 3),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              nom,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}