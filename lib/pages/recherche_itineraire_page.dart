import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/lieux_data.dart';
import '../services/position_service.dart';
import '../theme.dart';
import '../utils/validateurs.dart';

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

  @override
  void initState() {
    super.initState();
    // Le départ est rempli directement avec la position de l'utilisateur
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _utiliserPosition(pourDepart: true, silencieux: true);
    });
  }

  @override
  void dispose() {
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
      }
    }
    if (probleme != null && !silencieux) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(probleme)),
      );
    }
  }

  void _choisirDepart(Lieu lieu) {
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
  }

  void _rechercher() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.push('/resultats', extra: (_depart!, _destination!));
  }

  String? _validerLieu(String? valeur, Lieu? choisi, String champ) {
    return validerObligatoire(valeur, champ) ??
        (choisi == null ? 'Lieu pas encore disponible : choisissez-en un dans la liste' : null);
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          const Icon(Icons.help_outline, size: 48, color: Colors.black26),
          const SizedBox(height: 8),
          const Text(
            'Ce lieu n’est pas encore disponible',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Vérifiez l’orthographe ou choisissez le lieu sur la carte.',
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
              onChanged: (_) => setState(() {
                _depart = null;
                _champActif = 0;
              }),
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
              onChanged: (_) => setState(() {
                _destination = null;
                _champActif = 1;
              }),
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