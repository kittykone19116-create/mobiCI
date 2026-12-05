import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../data/lieux_data.dart';
import '../data/signalements_store.dart';
import '../models/signalement.dart';
import '../services/position_service.dart';
import '../theme.dart';
import '../utils/validateurs.dart';

class SignalerPage extends StatefulWidget {
  const SignalerPage({super.key});

  @override
  State<SignalerPage> createState() => _SignalerPageState();
}

class _SignalerPageState extends State<SignalerPage> {
  // Ordre de la maquette 5
  static const _types = [
    TypeSignalement.embouteillage,
    TypeSignalement.inondation,
    TypeSignalement.autre,
    TypeSignalement.changementArret,
  ];

  final _formKey = GlobalKey<FormState>();
  final _localisationCtrl = TextEditingController(text: 'Localisation en cours…');
  final _commentaire = TextEditingController();
  final _selecteur = ImagePicker();

  int? _choix; // null = aucun type choisi (bouton Envoyer grisé)
  final List<String> _photos = [];
  LatLng? _position;
  String _lieuProche = '';
  bool _envoye = false;

  @override
  void initState() {
    super.initState();
    _localiser();
  }

  @override
  void dispose() {
    _localisationCtrl.dispose();
    _commentaire.dispose();
    super.dispose();
  }

  // L'application sait directement où se trouve la personne
  Future<void> _localiser() async {
    final (position, statut) = await PositionService.positionActuelle();
    if (!mounted) return;
    setState(() {
      _position = position;
      if (position == null) {
        _lieuProche = '';
        _localisationCtrl.text = PositionService.message(statut);
      } else {
        _lieuProche = lieuLePlusProche(position).$1.nom;
        _localisationCtrl.text = 'Ma position actuelle (près de $_lieuProche)';
      }
    });
  }

  Future<void> _prendrePhoto() async {
    if (_photos.length >= 3) return;
    try {
      final photo = await _selecteur.pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (photo == null || !mounted) return;
      setState(() => _photos.add(photo.path));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir l’appareil photo.')),
      );
    }
  }

  void _envoyer() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ajouterSignalement(
      Signalement(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: _types[_choix!],
        position: _position!,
        lieu: _lieuProche,
        date: DateTime.now(),
        commentaire: _commentaire.text.trim(),
        photos: List.of(_photos),
      ),
    );
    setState(() => _envoye = true);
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
      body: _envoye ? _confirmation() : _formulaire(),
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
            controller: _localisationCtrl,
            readOnly: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.my_location),
              suffixIcon: IconButton(
                tooltip: 'Actualiser ma position',
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  setState(() {
                    _position = null;
                    _localisationCtrl.text = 'Localisation en cours…';
                  });
                  _localiser();
                },
              ),
              border: const OutlineInputBorder(),
            ),
            validator: (_) => _position == null
                ? 'Position introuvable : activez la localisation'
                : null,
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
    final type = _types[i];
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
                Icon(type.icone, size: 20, color: type.couleur),
                const SizedBox(width: 8),
                Expanded(child: Text(type.libelle)),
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
            for (var i = 0; i < _photos.length; i++) _miniature(i),
            if (_photos.length < 3)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _prendrePhoto,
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
                        'Prendre',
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

  Widget _miniature(int i) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(_photos[i]),
            width: 84,
            height: 84,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: InkWell(
            onTap: () => setState(() => _photos.removeAt(i)),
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

  Widget _confirmation() {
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
              border: Border.all(color: CouleursMobiCI.woroWoro, width: 3),
            ),
            child: const Icon(
              Icons.check,
              size: 40,
              color: CouleursMobiCI.woroWoro,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Signalement envoyé',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Merci ! Il apparaît maintenant sur les trajets concernés, '
            'avec l’heure.',
            textAlign: TextAlign.center,
          ),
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