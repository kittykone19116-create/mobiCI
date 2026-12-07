import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/lieux_data.dart';
import '../services/position_service.dart';
import '../services/voix_service.dart';
import '../theme.dart';
import '../utils/validateurs.dart';
import '../widgets/bouton_voix.dart';

class RechercheItinerairePage extends StatefulWidget {
  const RechercheItinerairePage({super.key});

  @override
  State<RechercheItinerairePage> createState() =>
      _RechercheItinerairePageState();
}

class _RechercheItinerairePageState extends State<RechercheItinerairePage> {
  final _formKey = GlobalKey<FormState>();
  final _departCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final _departFocus = FocusNode();
  final _destFocus = FocusNode();

  Lieu? _depart; // lieu choisi dans la liste
  Lieu? _destination;
  int? _champActif; // 0 = départ, 1 = destination : le champ où l'on tape
  Timer? _minuterie; // attend la fin de la frappe avant de lire les suggestions
  String _prefixeVocal = ''; // confirmation lue juste avant le champ suivant

  @override
  void initState() {
    super.initState();
    // La voix annonce le champ dans lequel l'utilisateur entre
    _departFocus.addListener(() {
      if (_departFocus.hasFocus) {
        VoixService.parler('Champ départ. Tapez le lieu de départ.');
      }
    });
    _destFocus.addListener(() {
      if (_destFocus.hasFocus) {
        VoixService.parler(
          '${_prefixeVocal}Champ destination. Tapez le lieu d’arrivée.',
        );
        _prefixeVocal = '';
      }
    });
    // Le départ est rempli directement avec la position de l'utilisateur
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _utiliserPosition(pourDepart: true, silencieux: true);
    });
  }

  @override
  void dispose() {
    _minuterie?.cancel();
    _departCtrl.dispose();
    _destCtrl.dispose();
    _departFocus.dispose();
    _destFocus.dispose();
    super.dispose();
  }

  bool get _pret =>
      _depart != null &&
      _destination != null &&
      _depart!.id != _destination!.id;

  // Lit les premières suggestions, une fois la frappe terminée
  void _annoncerSuggestions(String saisie) {
    _minuterie?.cancel();
    if (saisie.trim().isEmpty) return;
    _minuterie = Timer(const Duration(milliseconds: 800), () {
      final resultats = chercherLieux(saisie, max: 3);
      VoixService.parler(
        resultats.isEmpty
            ? 'Ce lieu n’est pas encore disponible.'
            : 'Suggestions : ${resultats.map((l) => l.nom).join(', ')}.',
      );
    });
  }

  Future<void> _utiliserPosition({
    required bool pourDepart,
    bool silencieux = false,
  }) async {
    final (position, statut) = await PositionService.positionActuelle();
    if (!mounted) return;
    String? probleme;
    if (position == null) {
      probleme = PositionService.message(statut);
    } else {
      final (proche, metres) = lieuLePlusProche(position);
      if (metres > 20000) {
        probleme = 'Aucun arrêt enregistré près de vous.';
      } else {
        // Ne pas écraser ce que l'utilisateur a déjà tapé
        if (silencieux && _departCtrl.text.trim().isNotEmpty) return;
        setState(() {
          final texte = 'Ma position · près de ${proche.nom}';
          if (pourDepart) {
            _depart = proche;
            _departCtrl.text = texte;
          } else {
            _destination = proche;
            _destCtrl.text = texte;
          }
          _champActif = null;
        });
        VoixService.parler(
          '${pourDepart ? 'Départ' : 'Destination'} : ma position, '
          'près de ${proche.nom}.',
        );
      }
    }
    if (probleme != null && !silencieux) {
      VoixService.parler(probleme);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(probleme)),
      );
    }
  }

  void _choisirDepart(Lieu lieu) {
    _prefixeVocal = 'Départ : ${lieu.nom}. ';
    setState(() {
      _depart = lieu;
      _departCtrl.text = lieu.nom;
      _champActif = null;
    });
    _destFocus.requestFocus();
  }

  void _choisirDestination(Lieu lieu) {
    setState(() {
      _destination = lieu;
      _destCtrl.text = lieu.nom;
      _champActif = null;
    });
    _destFocus.unfocus();
    VoixService.parler(
      'Destination : ${lieu.nom}. Vous pouvez appuyer sur rechercher.',
    );
  }

  void _rechercher() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.push('/resultats', extra: (_depart!, _destination!));
  }

  String? _validerLieu(String? valeur, Lieu? choisi, String champ) {
    return validerObligatoire(valeur, champ) ??
        (choisi == null
            ? 'Lieu pas encore disponible : choisissez-en un dans la liste'
            : null);
  }

  // Suggestions sous le champ où l'on tape, mises à jour à chaque lettre
  Widget _suggestions({
    required int champ,
    required String saisie,
    required Lieu? choisi,
    required void Function(Lieu) onChoisir,
  }) {
    if (_champActif != champ || saisie.trim().isEmpty || choisi != null) {
      return const SizedBox.shrink();
    }
    final resultats = chercherLieux(saisie);
    if (resultats.isEmpty) return _aucunLieu();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: CouleursMobiCI.fond,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: [
            for (final lieu in resultats)
              ListTile(
                dense: true,
                leading: const Icon(Icons.place_outlined),
                title: Text(lieu.nom),
                onTap: () => onChoisir(lieu),
              ),
          ],
        ),
      ),
    );
  }

  Widget _aucunLieu() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(Icons.help_outline, size: 48, color: Colors.black26),
          SizedBox(height: 8),
          Text(
            'Ce lieu n’est pas encore disponible',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            'MobiCI couvre pour l’instant les lieux de la liste. '
            'Essayez un lieu proche.',
            textAlign: TextAlign.center,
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
        title: const Text('Itinéraire'),
        actions: const [BoutonVoix()],
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _departCtrl,
              focusNode: _departFocus,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Départ',
                prefixIcon: const Icon(Icons.trip_origin),
                suffixIcon: IconButton(
                  tooltip: 'Utiliser ma position',
                  icon: const Icon(Icons.my_location),
                  onPressed: () => _utiliserPosition(pourDepart: true),
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) {
                setState(() {
                  _depart = null;
                  _champActif = 0;
                });
                _annoncerSuggestions(v);
              },
              validator: (v) => _validerLieu(v, _depart, 'Le départ'),
            ),
            _suggestions(
              champ: 0,
              saisie: _departCtrl.text,
              choisi: _depart,
              onChoisir: _choisirDepart,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _destCtrl,
              focusNode: _destFocus,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Destination',
                prefixIcon: const Icon(Icons.place),
                suffixIcon: IconButton(
                  tooltip: 'Utiliser ma position',
                  icon: const Icon(Icons.my_location),
                  onPressed: () => _utiliserPosition(pourDepart: false),
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) {
                setState(() {
                  _destination = null;
                  _champActif = 1;
                });
                _annoncerSuggestions(v);
              },
              validator: (v) =>
                  _validerLieu(v, _destination, 'La destination') ??
                  ((_depart != null &&
                          _destination != null &&
                          _depart!.id == _destination!.id)
                      ? 'Le départ et la destination doivent être différents'
                      : null),
            ),
            _suggestions(
              champ: 1,
              saisie: _destCtrl.text,
              choisi: _destination,
              onChoisir: _choisirDestination,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _pret ? _rechercher : null,
                child: const Text('Rechercher'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}