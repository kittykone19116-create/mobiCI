import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';
import '../utils/validateurs.dart';

// Les 4 états dessinés sur la maquette 5 de la fiche J1
enum EtatSignaler { formulaireVide, pasDeConnexion, envoiReussi, enAttente }

class SignalerPage extends StatefulWidget {
  const SignalerPage({super.key, this.etat = EtatSignaler.formulaireVide});

  final EtatSignaler etat;

  @override
  State<SignalerPage> createState() => _SignalerPageState();
}

class _SignalerPageState extends State<SignalerPage> {
  static const _types = [
    'Embouteillage',
    'Inondation',
    'Autre perturbation',
    'Changement d’arrêt',
  ];

  final _formKey = GlobalKey<FormState>();
  final _localisation = TextEditingController(text: 'Ma position actuelle');
  final _commentaire = TextEditingController();

  // Index du type choisi ; null = aucun (bouton Envoyer grisé)
  int? _choix;

  // Nombre de photos ajoutées (maximum 3, simulation sans appareil photo)
  int _photos = 0;

  @override
  void initState() {
    super.initState();
    if (widget.etat == EtatSignaler.pasDeConnexion) {
      _choix = 0; // « Embouteillage » est coché sur la maquette
      _photos = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _afficherDialogue();
      });
    }
  }

  @override
  void dispose() {
    _localisation.dispose();
    _commentaire.dispose();
    super.dispose();
  }

  void _envoyer() {
    // Arrêt si un champ est invalide
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.pop(_types[_choix!]);
  }

  void _afficherDialogue() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pas de connexion internet'),
        content: const Text(
          'Passez en mode hors-ligne : votre signalement sera envoyé au '
          'retour du réseau.',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Signaler'),
      ),
      body: switch (widget.etat) {
        EtatSignaler.envoiReussi => const _Confirmation(
            icone: Icons.check,
            couleur: CouleursMobiCI.woroWoro,
            titre: 'Signalement envoyé',
            texte: 'Merci ! Il apparaît maintenant sur la carte avec l’heure.',
          ),
        EtatSignaler.enAttente => const _Confirmation(
            icone: Icons.more_horiz,
            couleur: CouleursMobiCI.orange,
            titre: 'Signalement en attente',
            texte: 'Pas de connexion : il sera envoyé automatiquement au '
                'retour du réseau.',
          ),
        _ => _formulaire(),
      },
    );
  }

  Widget _formulaire() {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Type de problème',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _types.length; i++) _tuileType(i),
          const SizedBox(height: 16),
          const Text(
            'Localisation',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _localisation,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.place),
              border: OutlineInputBorder(),
            ),
            validator: (v) => validerObligatoire(v, 'La localisation'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Commentaire (facultatif)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _commentaire,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            validator: (v) => validerLongueurMax(v, 200, 'Le commentaire'),
          ),
          const SizedBox(height: 16),
          _sectionPhotos(),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: FilledButton(
              // grisé tant qu'aucun type n'est choisi
              onPressed: _choix == null ? null : _envoyer,
              child: const Text('Envoyer'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tuileType(int i) {
    final choisi = _choix == i;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: CouleursMobiCI.fond,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _choix = i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Icon(
                  choisi
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: CouleursMobiCI.orange,
                ),
                const SizedBox(width: 12),
                Text(_types[i]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionPhotos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Photos (facultatif)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _photos; i++) _miniature(),
            if (_photos < 3)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _photos++),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CouleursMobiCI.orange, width: 2),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo, color: CouleursMobiCI.orange),
                      SizedBox(height: 4),
                      Text(
                        'Ajouter',
                        style: TextStyle(
                          fontSize: 12,
                          color: CouleursMobiCI.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Jusqu’à 3 photos.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _miniature() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: CouleursMobiCI.fond,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.image, size: 36, color: Colors.black38),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: InkWell(
            onTap: () => setState(() => _photos--),
            child: const CircleAvatar(
              radius: 11,
              backgroundColor: CouleursMobiCI.rouge,
              child: Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

// Écran de confirmation (envoi réussi ou en attente)
class _Confirmation extends StatelessWidget {
  const _Confirmation({
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.texte,
  });

  final IconData icone;
  final Color couleur;
  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: couleur, width: 3),
            ),
            child: Icon(icone, size: 40, color: couleur),
          ),
          const SizedBox(height: 20),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(texte, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Retour à la carte'),
            ),
          ),
        ],
      ),
    );
  }
}