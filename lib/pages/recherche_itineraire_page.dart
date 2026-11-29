import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';
import '../utils/validateurs.dart';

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

  static const _favoris = ['Abobo → Adjamé', 'Abobo → Cocody'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _depart;
  late final TextEditingController _destination;

  @override
  void initState() {
    super.initState();
    final etat = widget.etat;
    _depart = TextEditingController(
      text: etat == EtatRecherche.champsVides ? '' : 'Gare d’Abobo',
    );
    _destination = TextEditingController(
      text: switch (etat) {
        EtatRecherche.champsVides => '',
        EtatRecherche.suggestions => 'Adj',
        EtatRecherche.aucunResultat => 'Xyzt',
        EtatRecherche.pasDeConnexion => 'Adjamé · Liberté',
      },
    );
    _depart.addListener(_majBouton);
    _destination.addListener(_majBouton);

    if (etat == EtatRecherche.pasDeConnexion) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _afficherDialogue();
      });
    }
  }

  @override
  void dispose() {
    _depart.dispose();
    _destination.dispose();
    super.dispose();
  }

  void _majBouton() => setState(() {});

  // Bouton actif quand les deux champs sont remplis. Dans l'état
  // « suggestions » de la maquette, il reste gris : la destination n'est
  // pas encore choisie dans la liste.
  bool get _actif =>
      _depart.text.trim().isNotEmpty &&
      _destination.text.trim().isNotEmpty &&
      widget.etat != EtatRecherche.suggestions;

  void _rechercher() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.push('/resultats');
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

    return Scaffold(
      appBar: AppBar(title: const Text('Itinéraire')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _depart,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Départ',
                prefixIcon: Icon(Icons.trip_origin),
                border: OutlineInputBorder(),
              ),
              validator: (v) => validerObligatoire(v, 'Le départ'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _destination,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Destination',
                prefixIcon: Icon(Icons.place),
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  validerObligatoire(v, 'La destination') ??
                  validerDifferent(v, _depart.text),
            ),
            const SizedBox(height: 16),
            if (etat == EtatRecherche.suggestions) ...[
              for (final s in _suggestions) _tuile(s),
              const SizedBox(height: 8),
            ],
            if (etat != EtatRecherche.aucunResultat)
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _actif ? _rechercher : null,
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
      ),
    );
  }
}