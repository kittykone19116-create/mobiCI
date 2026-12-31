import '../services/voix_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/fond_hors_ligne.dart';
import '../widgets/bandeau_hors_ligne.dart';
import '../widgets/bouton_voix.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../data/lieux_data.dart';
import '../data/moteur_itineraires.dart';
import '../data/signalements_store.dart';
import '../models/itineraire.dart';
import '../models/ligne.dart';
import '../models/signalement.dart';
import '../theme.dart';

// Un seul trait pour le trajet, quel que soit le mode de transport
const _couleurTrajet = Color(0xFF455A64);

String _formaterDuree(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')}';
}

String _ilYa(DateTime date) {
  final m = DateTime.now().difference(date).inMinutes;
  if (m < 1) return 'à l’instant';
  if (m < 60) return 'il y a $m min';
  final h = m ~/ 60;
  if (h < 24) return 'il y a $h h';
  return 'il y a ${h ~/ 24} j';
}

class ResultatsItinerairePage extends StatefulWidget {
  const ResultatsItinerairePage({
    super.key,
    required this.depart,
    required this.arrivee,
  });

  final Lieu depart;
  final Lieu arrivee;

  @override
  State<ResultatsItinerairePage> createState() =>
      _ResultatsItinerairePageState();
}

class _ResultatsItinerairePageState extends State<ResultatsItinerairePage> {
  ModeTransport? _mode; // null = tous les modes
  int _choix = 0;
  late List<Itineraire> _resultats;

  @override
  void initState() {
    super.initState();
    _calculer();
  }

  void _calculer() {
    _resultats = chercherItineraires(
      widget.depart,
      widget.arrivee,
      mode: _mode,
    );
    _choix = 0;
        VoixService.parler(
      _resultats.isEmpty
          ? 'Itinéraire pas encore disponible.'
          : '${_resultats.length} '
              'itinéraire${_resultats.length > 1 ? 's' : ''} trouvé'
              '${_resultats.length > 1 ? 's' : ''}. '
              'Le plus rapide : ${_resultats.first.resume}, '
              'environ ${_resultats.first.dureeMinutes} minutes.',
    );
  }

  void _changerMode(ModeTransport? mode) {
    setState(() {
      _mode = mode;
      _calculer();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Signalement>>(
      valueListenable: signalements,
      builder: (context, tous, _) {
        final selection = _resultats.isEmpty ? null : _resultats[_choix];
        final surTrajet = selection == null
            ? <SignalementSurTrajet>[]
            : signalementsSurTrajet(selection.trace, tous);
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'),
            ),
            title: Text(
              '${widget.depart.nom} → ${widget.arrivee.nom}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
            actions: const [BoutonVoix()],
          ),
          body: Column(
            children: [
             const BandeauHorsLigne(margin: EdgeInsets.fromLTRB(16, 8, 16, 8)),
              SizedBox(height: 260, child: _carte(selection, surTrajet)),
              const SizedBox(height: 8),
              _filtres(),
              const SizedBox(height: 8),
              Expanded(
                child: _resultats.isEmpty
                    ? _aucunItineraire()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          for (var i = 0; i < _resultats.length; i++)
                            _carteItineraire(i),
                          _listeSignalements(surTrajet),
                          const SizedBox(height: 8),
                          _lignesFirestore(),
                          const Text('Durées et tarifs : estimations.'),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Carte : trajet d'une couleur, signalements colorés par-dessus, légende
  Widget _carte(Itineraire? selection, List<SignalementSurTrajet> surTrajet) {
    final points = selection?.trace ??
        [widget.depart.position, widget.arrivee.position];
    return Stack(
      children: [
        FlutterMap(
          key: ValueKey('$_mode-$_choix-${_resultats.length}'),
          options: MapOptions(
          backgroundColor: const Color(0xFFF3F1EA),
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(points),
              padding: const EdgeInsets.all(40),
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
          const FondHorsLigne(),
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.mobici',
                    evictErrorTileStrategy:
                  EvictErrorTileStrategy.notVisibleRespectMargin,
            ),
            
            if (selection != null)
              PolylineLayer(
                polylines: [
                  for (final s in selection.segments)
                    Polyline(
                      points: s.trace,
                      strokeWidth: 6,
                      color: _couleurTrajet,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                    ),
                  // Les morceaux touchés par un signalement, dans sa couleur
                  for (final st in surTrajet)
                    Polyline(
                      points: st.troncon,
                      strokeWidth: 9,
                      color: st.signalement.type.couleur,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                    ),
                ],
              ),
            MarkerLayer(
              markers: [
                if (selection != null)
                  for (final s in selection.segments.skip(1))
                    Marker(
                      point: s.monter.position,
                      width: 22,
                      height: 22,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(width: 3),
                        ),
                      ),
                    ),
                for (final st in surTrajet)
                  Marker(
                    point: st.signalement.position,
                    width: 34,
                    height: 34,
                    child: Container(
                      decoration: BoxDecoration(
                        color: st.signalement.type.couleur,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        st.signalement.type.icone,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                Marker(
                  point: widget.depart.position,
                  width: 28,
                  height: 28,
                  child: Container(
                    decoration: BoxDecoration(
                      color: CouleursMobiCI.woroWoro,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
                Marker(
                  point: widget.arrivee.position,
                  width: 40,
                  height: 40,
                  alignment: Alignment.topCenter,
                  child: const Icon(
                    Icons.location_on,
                    size: 40,
                    color: CouleursMobiCI.rouge,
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
        const Positioned(left: 8, bottom: 8, child: _Legende()),
      ],
    );
  }

  Widget _filtres() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _Filtre(
            texte: 'Tous',
            selectionne: _mode == null,
            onTap: () => _changerMode(null),
          ),
          for (final m in ModeTransport.values) ...[
            const SizedBox(width: 8),
            _Filtre(
              texte: m.libelle,
              selectionne: _mode == m,
              onTap: () => _changerMode(m),
            ),
          ],
        ],
      ),
    );
  }

  Widget _carteItineraire(int i) {
    final it = _resultats[i];
    final choisi = i == _choix;
    final tarif = it.tarifFcfa == null
        ? 'Tarif : pas encore disponible'
        : '≈ ${it.tarifFcfa} FCFA (estimation)';
    final corr = it.correspondances == 0
        ? 'Sans correspondance'
        : '${it.correspondances} correspondance'
            '${it.correspondances > 1 ? 's' : ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _choix = i),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: choisi ? CouleursMobiCI.orange : Colors.black26,
              width: choisi ? 2 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                it.resume,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Durée : ≈ ${_formaterDuree(it.dureeMinutes)}',
                style: const TextStyle(fontSize: 16),
              ),
              Text(tarif, style: const TextStyle(color: Colors.black54)),
              Text(corr, style: const TextStyle(color: Colors.black54)),
              for (final s in it.segments.skip(1))
                Text(
                  'Changement : ${s.monter.nom}',
                  style: const TextStyle(color: CouleursMobiCI.orange),
                ),
              if (choisi) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () =>
                        context.push('/trajet/courant', extra: it),
                    child: const Text('Voir les étapes'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Liste écrite des signalements : la couleur ne suffit pas à elle seule
  Widget _listeSignalements(List<SignalementSurTrajet> surTrajet) {
    if (surTrajet.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text('Aucun signalement sur ce trajet.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Signalements sur ce trajet',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final st in surTrajet)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: st.signalement.type.couleur,
                  child: Icon(
                    st.signalement.type.icone,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        st.signalement.type.libelle,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                                            Text(
                        '${st.signalement.lieu} · ${_ilYa(st.signalement.date)}'
                        '${st.signalement.statut == StatutEnvoi.enAttente ? ' · en attente d’envoi' : ''}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Lit la collection « lignes » de Firestore, en direct
  Widget _lignesFirestore() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('lignes').snapshots(),
      builder: (context, resultat) {
        if (resultat.hasError) return Text('Erreur : ${resultat.error}');
        if (!resultat.hasData) return const Text('Chargement...');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lignes enregistrées (Firebase)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            for (final doc in resultat.data!.docs)
              ListTile(
               title: Text('${doc['nom']}'),
               subtitle: Text('${doc['mode']} · ${doc['tarif']} FCFA'),
              ),
          ],
        );
      },
    );
  }
  Widget _aucunItineraire() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 16),
        const Icon(Icons.block, size: 64, color: Colors.black26),
        const SizedBox(height: 16),
        const Text(
          'Itinéraire pas encore disponible',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _mode != null
              ? 'Aucune ligne de ce mode ne relie ces deux lieux. '
                  'Essayez « Tous ».'
              : 'Cette liaison n’est pas encore dans MobiCI. Essayez un autre départ ou une autre destination.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Center(
          child: FilledButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go('/recherche'),
            child: const Text('Modifier la recherche'),
          ),
        ),
      ],
    );
  }
}

// Légende : une couleur par type de signalement
class _Legende extends StatelessWidget {
  const _Legende();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final t in TypeSignalement.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 18,
                    height: 5,
                    decoration: BoxDecoration(
                      color: t.couleur,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(t.libelle, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Filtre extends StatelessWidget {
  const _Filtre({
    required this.texte,
    required this.selectionne,
    required this.onTap,
  });

  final String texte;
  final bool selectionne;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selectionne ? CouleursMobiCI.orange : CouleursMobiCI.fond,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selectionne ? CouleursMobiCI.orange : Colors.black54,
          ),
        ),
        child: Text(
          texte,
          style: TextStyle(
            color: selectionne ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}