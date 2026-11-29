import 'package:flutter/material.dart';
import '../theme.dart';

// Les 4 états dessinés sur la maquette 2 de la fiche J1
enum EtatRecherche { champsVides, suggestions, aucunResultat, pasDeConnexion }

class RechercheItinerairePage extends StatefulWidget {
  const RechercheItinerairePage({
    super.key,
    this.etat = EtatRecherche.champsVides,
  });

  final EtatRecherche etat;

  @override
  State<RechercheItinerairePage> createState() =>
      _RechercheItinerairePageState();
}

class _RechercheItinerairePageState extends State<RechercheItinerairePage> {
  static const _suggestions = [
    'Adjamé · Liberté',
    'Adjamé · gare routière',
    'Adjamé · Renault',
  ];

  static const _favoris = [
    'Abobo → Adjamé',
    'Abobo → Cocody',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.etat == EtatRecherche.pasDeConnexion) {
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
          'Passez en mode hors-ligne : les lieux et les lignes enregistrés '
          'sur le téléphone restent disponibles.',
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

  Widget _champ(String indice, String? valeur) {
    return TextFormField(
      initialValue: valeur,
      decoration: InputDecoration(
        hintText: indice,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _tuile(String texte, {bool favori = false}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: CouleursMobiCI.fond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          if (favori) ...[
            const Icon(Icons.star, size: 18),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(texte)),
        ],
      ),
    );
  }

  Widget _aucunResultat() {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          const Icon(Icons.help_outline, size: 64, color: Colors.black26),
          const SizedBox(height: 16),
          const Text(
            'Aucun lieu trouvé',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Vérifiez l’orthographe ou choisissez le lieu sur la carte.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {},
            child: const Text('Choisir sur la carte'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final etat = widget.etat;

    final String? depart =
        etat == EtatRecherche.champsVides ? null : 'Gare d’Abobo';
    final String? destination = switch (etat) {
      EtatRecherche.champsVides => null,
      EtatRecherche.suggestions => 'Adj',
      EtatRecherche.aucunResultat => 'Xyzt',
      EtatRecherche.pasDeConnexion => 'Adjamé · Liberté',
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {},
        ),
        title: const Text('Itinéraire'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _champ('Départ', depart),
          const SizedBox(height: 12),
          _champ('Destination', destination),
          const SizedBox(height: 16),
          if (etat == EtatRecherche.suggestions) ...[
            for (final s in _suggestions) _tuile(s),
            const SizedBox(height: 8),
          ],
          if (etat != EtatRecherche.aucunResultat)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                // grisé tant que la recherche n'est pas prête
                onPressed:
                    etat == EtatRecherche.pasDeConnexion ? () {} : null,
                child: const Text('Rechercher'),
              ),
            ),
          if (etat == EtatRecherche.champsVides ||
              etat == EtatRecherche.pasDeConnexion) ...[
            const SizedBox(height: 24),
            const Text(
              'Trajets favoris',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final f in _favoris) _tuile(f, favori: true),
          ],
          if (etat == EtatRecherche.aucunResultat) _aucunResultat(),
        ],
      ),
    );
  }
}