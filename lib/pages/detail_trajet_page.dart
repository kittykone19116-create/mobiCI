import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';

// Les 4 états dessinés sur la maquette 4 de la fiche J1
enum EtatDetail { normal, incomplet, arretIntrouvable, perteReseau }

// Couleur du rond : vert = étape en cours, orange = à venir, gris = sans données
enum _StatutEtape { courante, aVenir, indisponible }

class DetailTrajetPage extends StatelessWidget {
  const DetailTrajetPage({super.key, this.etat = EtatDetail.normal});

  final EtatDetail etat;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Détail du trajet'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Abobo → Cocody · ≈ 50 min',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ..._contenu(),
        ],
      ),
    );
  }

  List<Widget> _contenu() {
    switch (etat) {
      case EtatDetail.normal:
        return [
          const _Etape(
            numero: 1,
            titre: 'Monter · Gbaka',
            sousTitre: 'Gare d’Abobo, direction Adjamé',
            statut: _StatutEtape.courante,
          ),
          const _Etape(
            numero: 2,
            titre: 'Descendre',
            sousTitre: 'Adjamé · Liberté',
          ),
          const _Etape(
            numero: 3,
            titre: 'Monter · Wôrô-wôrô',
            sousTitre: 'Adjamé, direction Cocody',
          ),
          const _Etape(
            numero: 4,
            titre: 'Descendre',
            sousTitre: 'Cocody · carrefour',
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () {},
              child: const Text('Démarrer le trajet'),
            ),
          ),
        ];
      case EtatDetail.incomplet:
        return const [
          _Bandeau(
            texte: 'Itinéraire incomplet : l’étape 3 n’a pas de données.',
            fond: CouleursMobiCI.avertissement,
            couleurTexte: Color(0xFF7A5A00),
            bordure: Colors.black26,
          ),
          SizedBox(height: 16),
          _Etape(
            numero: 1,
            titre: 'Monter · Gbaka',
            sousTitre: 'Gare d’Abobo, direction Adjamé',
          ),
          _Etape(
            numero: 2,
            titre: 'Descendre',
            sousTitre: 'Adjamé · Liberté',
          ),
          _Etape(
            numero: 3,
            titre: 'Monter · Wôrô-wôrô',
            sousTitre: 'Données indisponibles',
            statut: _StatutEtape.indisponible,
          ),
          _Etape(
            numero: 4,
            titre: 'Descendre',
            sousTitre: 'Données indisponibles',
            statut: _StatutEtape.indisponible,
          ),
        ];
      case EtatDetail.arretIntrouvable:
        return [
          const _Etape(
            numero: 1,
            titre: 'Monter · Gbaka',
            sousTitre: 'Gare d’Abobo, direction Adjamé',
          ),
          const _Etape(
            numero: 2,
            titre: 'Descendre',
            sousTitre: 'Adjamé · Liberté',
          ),
          const SizedBox(height: 24),
          const _Bandeau(
            texte: 'Arrêt de descente introuvable.',
            fond: Color(0xFFFDE3E0),
            couleurTexte: Color(0xFF8B1A10),
            bordure: CouleursMobiCI.rouge,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () {},
              child: const Text('Choisir un arrêt proche'),
            ),
          ),
        ];
      case EtatDetail.perteReseau:
        return const [
          _Bandeau(
            texte: 'Réseau perdu · dernier itinéraire enregistré',
            fond: CouleursMobiCI.avertissement,
            couleurTexte: Color(0xFF7A5A00),
            bordure: Colors.black26,
          ),
          SizedBox(height: 16),
          _Etape(
            numero: 1,
            titre: 'Monter · Gbaka',
            sousTitre: 'Gare d’Abobo, direction Adjamé',
          ),
          _Etape(
            numero: 2,
            titre: 'Descendre',
            sousTitre: 'Adjamé · Liberté',
            statut: _StatutEtape.courante,
          ),
          _Etape(
            numero: 3,
            titre: 'Monter · Wôrô-wôrô',
            sousTitre: 'Adjamé, direction Cocody',
          ),
          _Etape(
            numero: 4,
            titre: 'Descendre',
            sousTitre: 'Cocody · carrefour',
          ),
          SizedBox(height: 8),
          Text('Le suivi en direct est suspendu.'),
        ];
    }
  }
}

// Une étape numérotée du trajet
class _Etape extends StatelessWidget {
  const _Etape({
    required this.numero,
    required this.titre,
    required this.sousTitre,
    this.statut = _StatutEtape.aVenir,
  });

  final int numero;
  final String titre;
  final String sousTitre;
  final _StatutEtape statut;

  @override
  Widget build(BuildContext context) {
    final couleur = switch (statut) {
      _StatutEtape.courante => CouleursMobiCI.woroWoro,
      _StatutEtape.aVenir => CouleursMobiCI.orange,
      _StatutEtape.indisponible => const Color(0xFFA9B1BC),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: couleur,
            child: Text(
              '$numero',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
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
                Text(
                  sousTitre,
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Encadré d'avertissement ou d'erreur
class _Bandeau extends StatelessWidget {
  const _Bandeau({
    required this.texte,
    required this.fond,
    required this.couleurTexte,
    required this.bordure,
  });

  final String texte;
  final Color fond;
  final Color couleurTexte;
  final Color bordure;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: bordure),
      ),
      child: Text(
        texte,
        style: TextStyle(fontWeight: FontWeight.bold, color: couleurTexte),
      ),
    );
  }
}