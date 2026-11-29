import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';

// Les 4 états dessinés sur la maquette 3 de la fiche J1
enum EtatResultats {
  normal,
  chargement,
  aucunItineraire,
  estimationIndisponible,
}

class ResultatsItinerairePage extends StatelessWidget {
  const ResultatsItinerairePage({
    super.key,
    this.etat = EtatResultats.normal,
    this.onChoisir,
  });

  final EtatResultats etat;
  final VoidCallback? onChoisir; // appelé quand on touche un itinéraire

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Abobo → Cocody'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Filtres(),
          const SizedBox(height: 16),
          ..._contenu(),
        ],
      ),
    );
  }

  List<Widget> _contenu() {
    switch (etat) {
      case EtatResultats.normal:
        return [
          InkWell(
            onTap: onChoisir,
            child: const _CarteDirecte(tarif: 'Tarif estimé : ≈ 400 FCFA'),
          ),
          const SizedBox(height: 12),
          InkWell(onTap: onChoisir, child: const _CarteCorrespondance()),
          const SizedBox(height: 16),
          const Text('Durées et tarifs : estimations.'),
        ];
      case EtatResultats.chargement:
        return const [
          _BlocGris(),
          _BlocGris(),
          _BlocGris(),
          SizedBox(height: 16),
          Center(
            child: Text(
              'Recherche en cours…',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
        ];
      case EtatResultats.aucunItineraire:
        return [
          const SizedBox(height: 40),
          const Icon(Icons.block, size: 64, color: Colors.black26),
          const SizedBox(height: 16),
          const Text(
            'Aucun itinéraire trouvé',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Essayez un autre départ ou une autre destination.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton(
              onPressed: () {},
              child: const Text('Modifier la recherche'),
            ),
          ),
        ];
      case EtatResultats.estimationIndisponible:
        return [
          const _CarteDirecte(tarif: 'Tarif : estimation indisponible'),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CouleursMobiCI.avertissement,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Le tarif de cet itinéraire n’est pas encore connu.',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF7A5A00),
              ),
            ),
          ),
        ];
    }
  }
}

// Pastilles de filtre : Tous (sélectionnée), Gbaka, Wôrô-wôrô
class _Filtres extends StatelessWidget {
  const _Filtres();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        _Pastille(texte: 'Tous', selectionnee: true),
        SizedBox(width: 8),
        _Pastille(texte: 'Gbaka'),
        SizedBox(width: 8),
        _Pastille(texte: 'Wôrô-wôrô'),
      ],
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: selectionnee ? CouleursMobiCI.orange : CouleursMobiCI.fond,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selectionnee ? CouleursMobiCI.orange : Colors.black54,
        ),
      ),
      child: Text(
        texte,
        style: TextStyle(color: selectionnee ? Colors.white : Colors.black87),
      ),
    );
  }
}

// Carte « Gbaka (direct) », encadrée en orange
class _CarteDirecte extends StatelessWidget {
  const _CarteDirecte({required this.tarif});

  final String tarif;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CouleursMobiCI.orange, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gbaka (direct)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('Durée : ≈ 45 min', style: TextStyle(fontSize: 16)),
          Text(tarif, style: const TextStyle(color: Colors.black54)),
          const Text(
            'Sans correspondance',
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

// Carte « Gbaka puis Wôrô-wôrô » avec le détail des étapes
class _CarteCorrespondance extends StatelessWidget {
  const _CarteCorrespondance();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black26, width: 1.5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gbaka puis Wôrô-wôrô',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            '≈ 50 min · ≈ 450 FCFA · 1 correspondance',
            style: TextStyle(color: Colors.black54),
          ),
          SizedBox(height: 12),
          _Etape(
            titre: 'Abobo',
            sousTitre: 'Départ',
            ligneCouleur: CouleursMobiCI.gbaka,
            ligneLibelle: 'Gbaka',
          ),
          _Etape(
            titre: 'Adjamé · Liberté',
            sousTitre: 'CHANGEMENT : descendre ici',
            sousTitreCouleur: CouleursMobiCI.orange,
            ligneCouleur: CouleursMobiCI.woroWoro,
            ligneLibelle: 'Wôrô-wôrô',
          ),
          _Etape(
            titre: 'Cocody · carrefour',
            sousTitre: 'Descendre ici : destination',
          ),
        ],
      ),
    );
  }
}

// Une étape du trajet : un rond, un trait coloré vers l'étape suivante
class _Etape extends StatelessWidget {
  const _Etape({
    required this.titre,
    required this.sousTitre,
    this.sousTitreCouleur = Colors.black54,
    this.ligneCouleur,
    this.ligneLibelle,
  });

  final String titre;
  final String sousTitre;
  final Color sousTitreCouleur;
  final Color? ligneCouleur;
  final String? ligneLibelle;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(width: 2),
                  ),
                ),
                if (ligneCouleur != null)
                  Expanded(child: Container(width: 4, color: ligneCouleur)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: ligneCouleur != null ? 12 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(sousTitre, style: TextStyle(color: sousTitreCouleur)),
                  if (ligneLibelle != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      ligneLibelle!,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: ligneCouleur,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Bloc gris de l'état « chargement »
class _BlocGris extends StatelessWidget {
  const _BlocGris();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 110,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: CouleursMobiCI.fond,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}