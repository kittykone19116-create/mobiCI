import '../services/voix_service.dart';
import '../widgets/bouton_voix.dart';
import '../widgets/fond_hors_ligne.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../data/lieux_data.dart';
import '../data/signalements_store.dart';
import '../models/itineraire.dart';
import '../services/position_service.dart';
import '../theme.dart';
import '../utils/geometrie.dart';

String _formaterDistance(double metres) {
  if (metres < 1000) return '${metres.round()} m';
  return '${(metres / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

// Une consigne : monter ou descendre, à tant de mètres du début du trajet
class _Evenement {
  final String texte;
  final double abscisse;
  final bool monter;

  const _Evenement(this.texte, this.abscisse, {required this.monter});
}

class SuiviTrajetPage extends StatefulWidget {
  const SuiviTrajetPage({super.key, required this.itineraire});

  final Itineraire itineraire;

  @override
  State<SuiviTrajetPage> createState() => _SuiviTrajetPageState();
}

class _SuiviTrajetPageState extends State<SuiviTrajetPage> {
  static const _couleurTrajet = Color(0xFF455A64);
  static const _distance = Distance();

  late final List<LatLng> _trace;
  late final double _total;
  late final List<_Evenement> _evenements;
  late final List<SignalementSurTrajet> _surTrajet;
  late final Map<String, double> _abscissesSignalements;

  final _carte = MapController();
  bool _carteprete = false;
  StreamSubscription<Position>? _flux;
  Timer? _simulation;
  bool _simulationActive = false;
  double _simAbscisse = 0;

  LatLng? _position;
  double _abscisse = 0; // avancement le long du trajet, en mètres
  double _ecart = double.infinity; // distance entre la personne et le trajet
  bool _suivre = true; // la carte suit la personne
  bool _arrive = false;
  String? _alerteId;
    String? _dernierMessage;
  bool _arriveAnnoncee = false;
  ResultatPosition? _statut;

  Lieu get _depart => widget.itineraire.segments.first.monter;
  Lieu get _arrivee => widget.itineraire.segments.last.descendre;
  bool get _surLeTrajet => _position != null && _ecart <= 300;

  @override
  void initState() {
    super.initState();
    final it = widget.itineraire;
    _trace = it.trace;
    _total = longueur(_trace);
    _evenements = _construireEvenements(it);
    _surTrajet = signalementsSurTrajet(_trace, signalements.value);
    _abscissesSignalements = {
      for (final st in _surTrajet)
        st.signalement.id: projeter(_trace, st.signalement.position).$2,
    };
    _demarrerGps();
  }

  @override
  void dispose() {
    _flux?.cancel();
    _simulation?.cancel();
    _carte.dispose();
    super.dispose();
  }

  List<_Evenement> _construireEvenements(Itineraire it) {
    final res = <_Evenement>[];
    var decalage = 0.0;
    for (final s in it.segments) {
      final longueurSegment = longueur(s.trace);
      res.add(_Evenement(
        'Montez dans le ${s.ligne.mode.libelle} à ${s.monter.nom}',
        decalage,
        monter: true,
      ));
      res.add(_Evenement(
        'Descendez à ${s.descendre.nom}',
        decalage + longueurSegment,
        monter: false,
      ));
      decalage += longueurSegment;
    }
    return res;
  }

  // Suit la position GPS du téléphone
  Future<void> _demarrerGps() async {
    final (position, statut) = await PositionService.positionActuelle();
    if (!mounted) return;
    setState(() => _statut = statut);
    if (position == null) return;
    _mettreAJour(position);
    _flux = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((p) {
      if (!_simulationActive) _mettreAJour(LatLng(p.latitude, p.longitude));
    });
  }

  void _mettreAJour(LatLng p) {
    if (!mounted) return;
    final (ecart, abscisse) = projeter(_trace, p);
    setState(() {
      _position = p;
      _ecart = ecart;
      _abscisse = abscisse;
      _arrive = ecart <= 300 && _total - abscisse < 100;
    });
    if (_arrive) {
      if (!_arriveAnnoncee) {
        _arriveAnnoncee = true;
        VoixService.parler('Vous êtes arrivé à ${_arrivee.nom}.');
      }
    } else {
      _annoncerConsigne();
      // Un signalement approche : vibration, alerte à l'écran et à voix haute
      final alerte = _alerte();
      if (alerte != null && alerte.$1.signalement.id != _alerteId) {
        _alerteId = alerte.$1.signalement.id;
        HapticFeedback.heavyImpact();
        final s = alerte.$1.signalement;
        VoixService.parler(
          'Attention : ${s.type.libelle} dans ${_distanceParlee(alerte.$2)}, '
          '${s.lieu}.',
        );
      }
    }
    if (_suivre && _carteprete && ecart <= 300) _carte.move(p, 16);
  }

  // Signalement le plus proche devant la personne (moins de 1,5 km)
  (SignalementSurTrajet, double)? _alerte() {
    if (!_surLeTrajet) return null;
    (SignalementSurTrajet, double)? meilleure;
    for (final st in _surTrajet) {
      final reste = _abscissesSignalements[st.signalement.id]! - _abscisse;
      if (reste < -50 || reste > 1500) continue;
      if (meilleure == null || reste < meilleure.$2) meilleure = (st, reste);
    }
    return meilleure;
  }

  // Démo : une position fictive qui parcourt le trajet en une trentaine de secondes
  void _basculerSimulation() {
    if (_simulationActive) {
      _simulation?.cancel();
      setState(() => _simulationActive = false);
      return;
    }
    setState(() {
      _simulationActive = true;
      _suivre = true;
      _arrive = false;
      _simAbscisse = (_surLeTrajet && _abscisse < _total - 100) ? _abscisse : 0;
    });
    _simulation = Timer.periodic(const Duration(milliseconds: 500), (t) {
      _simAbscisse += _total / 60;
      if (_simAbscisse >= _total) {
        _simAbscisse = _total;
        t.cancel();
        if (mounted) setState(() => _simulationActive = false);
      }
      _mettreAJour(pointSurLigne(_trace, _simAbscisse));
    });
  }

  void _recentrer() {
    setState(() => _suivre = true);
    if (_surLeTrajet && _carteprete) _carte.move(_position!, 16);
  }

  void _terminer() => context.go('/');

  String _distanceParlee(double metres) {
    if (metres < 1000) return '${(metres / 10).round() * 10} mètres';
    return '${(metres / 1000).toStringAsFixed(1).replaceAll('.', ',')} kilomètres';
  }

  // Lit la consigne à l'approche de chaque montée ou descente
  void _annoncerConsigne() {
    if (!_surLeTrajet) return;
    final i = _evenements.indexWhere(
      (e) => e.monter ? _abscisse < e.abscisse + 60 : _abscisse < e.abscisse - 30,
    );
    if (i < 0) return;
    final e = _evenements[i];
    final reste = e.abscisse - _abscisse;
    final palier = reste < 30 ? 0 : (reste < 200 ? 1 : (reste < 500 ? 2 : 3));
    final cle = '$i-$palier';
    if (cle == _dernierMessage) return;
    _dernierMessage = cle;
    VoixService.parler(
      palier == 0 ? e.texte : '${e.texte}, dans ${_distanceParlee(reste)}',
    );
  }
  String _consigne() {
    if (_position == null) return 'Recherche de votre position…';
    if (!_surLeTrajet) {
      final d = _distance.as(LengthUnit.Meter, _position!, _depart.position);
      return 'Rejoignez le départ : ${_depart.nom} (à ${_formaterDistance(d)})';
    }
    final suivant = _evenements.firstWhere(
      (e) => e.monter ? _abscisse < e.abscisse + 60 : _abscisse < e.abscisse - 30,
      orElse: () => _evenements.last,
    );
    final reste = suivant.abscisse - _abscisse;
    if (reste < 30) return suivant.texte;
    return '${suivant.texte} · dans ${_formaterDistance(reste)}';
  }

  @override
  Widget build(BuildContext context) {
    final alerte = _alerte();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Trajet en cours'),
        actions: const [BoutonVoix()],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                _carteSuivi(),
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Column(
                    children: [
                      if (alerte != null) _bandeauAlerte(alerte),
                      if (_position != null && !_surLeTrajet)
                        const _Bandeau(
                          texte: 'Vous n’êtes pas sur le trajet.',
                        ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: FloatingActionButton.small(
                    heroTag: 'recentrer',
                    backgroundColor: Colors.white,
                    onPressed: _recentrer,
                    child: Icon(
                      _suivre ? Icons.my_location : Icons.location_searching,
                      color: CouleursMobiCI.busBateau,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Material(
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _panneau(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteSuivi() {
    return FlutterMap(
      mapController: _carte,
      options: MapOptions(
      backgroundColor: const Color(0xFFF3F1EA),
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(_trace),
          padding: const EdgeInsets.all(40),
        ),
        onMapReady: () => _carteprete = true,
        onPositionChanged: (camera, aGeste) {
          if (aGeste && _suivre) setState(() => _suivre = false);
        },
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
      const FondHorsLigne(),
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.mobici',
          evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
        ),
        PolylineLayer(
          polylines: [
            Polyline(
              points: _trace,
              strokeWidth: 6,
              color: _couleurTrajet,
              borderStrokeWidth: 2,
              borderColor: Colors.white,
            ),
            for (final st in _surTrajet)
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
            for (final st in _surTrajet)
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
              point: _depart.position,
              width: 26,
              height: 26,
              child: Container(
                decoration: BoxDecoration(
                  color: CouleursMobiCI.woroWoro,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
              ),
            ),
            Marker(
              point: _arrivee.position,
              width: 40,
              height: 40,
              alignment: Alignment.topCenter,
              child: const Icon(
                Icons.location_on,
                size: 40,
                color: CouleursMobiCI.rouge,
              ),
            ),
            if (_position != null)
              Marker(
                point: _position!,
                width: 40,
                height: 40,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0x402F7BD1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 18,
                      height: 18,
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
    );
  }

  // Alerte : un signalement approche sur le trajet
  Widget _bandeauAlerte((SignalementSurTrajet, double) alerte) {
    final s = alerte.$1.signalement;
    final reste = alerte.$2;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: s.type.couleur,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(s.type.icone, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              reste < 50
                  ? '${s.type.libelle} ici · ${s.lieu}'
                  : '${s.type.libelle} dans ${_formaterDistance(reste)} · '
                      '${s.lieu}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panneau() {
    if (_arrive) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: CouleursMobiCI.woroWoro,
                size: 32,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Vous êtes arrivé à ${_arrivee.nom}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _terminer,
              child: const Text('Terminer le trajet'),
            ),
          ),
        ],
      );
    }

    final probleme =
        _position == null && _statut != null && _statut != ResultatPosition.ok;
    final restant = _total - _abscisse;
    final minutes =
        (widget.itineraire.dureeMinutes * restant / _total).round().clamp(1, 999);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          probleme ? PositionService.message(_statut!) : _consigne(),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        if (_surLeTrajet) ...[
          const SizedBox(height: 4),
          Text(
            'Reste ${_formaterDistance(restant)} · ≈ $minutes min',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_abscisse / _total).clamp(0.0, 1.0).toDouble(),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/signaler'),
                icon: const Icon(Icons.report_problem),
                label: const Text('Signaler'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _terminer,
                child: const Text('Terminer'),
              ),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: _basculerSimulation,
          icon: Icon(_simulationActive ? Icons.pause : Icons.play_arrow),
          label: Text(
            _simulationActive
                ? 'Arrêter la simulation'
                : 'Simuler le déplacement (démo)',
          ),
        ),
      ],
    );
  }
}

class _Bandeau extends StatelessWidget {
  const _Bandeau({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: CouleursMobiCI.avertissement,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texte,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF7A5A00),
        ),
      ),
    );
  }
}