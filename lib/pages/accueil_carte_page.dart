import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../services/connexion_service.dart';
import '../services/position_service.dart';
import '../theme.dart';
import '../widgets/bandeau_hors_ligne.dart';
import '../widgets/bouton_voix.dart';
import '../widgets/fond_hors_ligne.dart';

class AccueilCartePage extends StatefulWidget {
  const AccueilCartePage({super.key});

  @override
  State<AccueilCartePage> createState() => _AccueilCartePageState();
}

class _AccueilCartePageState extends State<AccueilCartePage>
    with WidgetsBindingObserver {
  static const _centreAbidjan = LatLng(5.3600, -4.0050);

  final _carte = MapController();
  bool _carteprete = false;
  LatLng? _position;
  ResultatPosition? _statut; // null = recherche de la position en cours
  StreamSubscription<Position>? _fluxPosition;
  StreamSubscription<ServiceStatus>? _fluxService;
  bool _dialogueAffiche = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _localiser();

    // Quand la localisation est activée ou coupée dans les réglages
    if (!kIsWeb)
    _fluxService = Geolocator.getServiceStatusStream().listen((etat) {
      if (!mounted) return;
      if (etat == ServiceStatus.enabled) {
        _localiser();
      } else {
        _fluxPosition?.cancel();
        setState(() {
          _position = null;
          _statut = ResultatPosition.serviceDesactive;
        });
      }
    });

    ConnexionService.enLigne.addListener(_surChangementConnexion);
    if (!ConnexionService.enLigne.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _surChangementConnexion();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ConnexionService.enLigne.removeListener(_surChangementConnexion);
    _fluxPosition?.cancel();
    _fluxService?.cancel();
    _carte.dispose();
    super.dispose();
  }

  // Retour dans l'appli (par exemple après avoir activé la localisation)
  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) _localiser();
  }

  // Sans réseau : message de la maquette, une seule fois
  void _surChangementConnexion() {
    if (!mounted) return;
    if (ConnexionService.enLigne.value) {
      _dialogueAffiche = false;
      return;
    }
    if (_dialogueAffiche) return;
    _dialogueAffiche = true;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pas de connexion internet'),
        content: const Text(
          'Passez en mode hors-ligne : les données enregistrées sur le '
          'téléphone restent disponibles.',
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

  Future<void> _localiser() async {
    final (position, statut) = await PositionService.positionActuelle();
    if (!mounted) return;
    setState(() {
      _position = position;
      _statut = statut;
    });
    if (position != null) {
      if (_carteprete) _carte.move(position, 15);
      _suivrePosition();
    }
  }

  // Le point bleu suit le téléphone
  void _suivrePosition() {
    _fluxPosition?.cancel();
    _fluxPosition = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen(
      (p) {
        if (!mounted) return;
        setState(() {
          _position = LatLng(p.latitude, p.longitude);
          _statut = ResultatPosition.ok;
        });
      },
      onError: (_) {},
    );
  }

  void _relancer() {
    setState(() => _statut = null);
    _localiser();
  }

  Future<void> _corriger() async {
    switch (_statut) {
      case ResultatPosition.serviceDesactive:
        await Geolocator.openLocationSettings();
      case ResultatPosition.refuseeDefinitivement:
        await Geolocator.openAppSettings();
      default:
        _relancer();
    }
  }

  String get _libelleBouton => switch (_statut) {
        ResultatPosition.serviceDesactive => 'Activer',
        ResultatPosition.refuseeDefinitivement => 'Réglages',
        _ => 'Réessayer',
      };

  @override
  Widget build(BuildContext context) {
    final probleme = _statut != null && _statut != ResultatPosition.ok;
    return Scaffold(
      appBar: AppBar(
        title: const Text('MobiCI'),
        actions: const [BoutonVoix()],
      ),
      body: Column(
        children: [
          const BandeauHorsLigne(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              readOnly: true,
              onTap: () => context.push('/recherche'),
              decoration: const InputDecoration(
                hintText: 'Où allez-vous ?',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _carte,
                      options: MapOptions(
                        // Fond affiché quand la carte n'est pas disponible
                        backgroundColor: const Color(0xFFF3F1EA),
                        initialCenter: _position ?? _centreAbidjan,
                        initialZoom: _position != null ? 15 : 11.5,
                        minZoom: 9,
                        maxZoom: 18,
                        onMapReady: () {
                          _carteprete = true;
                          if (_position != null) _carte.move(_position!, 15);
                        },
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        const FondHorsLigne(),
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.mobici',
                          evictErrorTileStrategy:
                              EvictErrorTileStrategy.notVisibleRespectMargin,
                        ),
                        // Le petit point bleu : la position du téléphone
                        if (_position != null)
                          MarkerLayer(
                            markers: [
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
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution(
                              '© OpenStreetMap contributors',
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (_statut == null)
                      const Positioned(
                        top: 10,
                        left: 10,
                        child: _Bulle(texte: 'Recherche de votre position…'),
                      ),
                    // Le message disparaît dès que la position est connue
                    if (probleme)
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: CouleursMobiCI.avertissement,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  PositionService.message(_statut!),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF7A5A00),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _corriger,
                                child: Text(_libelleBouton),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 28,
                      left: 12,
                      child: Material(
                        color: Colors.white,
                        elevation: 3,
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Ma position',
                          icon: const Icon(
                            Icons.my_location,
                            color: CouleursMobiCI.busBateau,
                          ),
                          onPressed: _relancer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => context.push('/signaler'),
                style: FilledButton.styleFrom(
                  backgroundColor: CouleursMobiCI.rouge,
                ),
                icon: const Icon(Icons.add),
                label: const Text('Signaler'),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: CouleursMobiCI.orange,
        onTap: (i) {
          if (i == 1) context.push('/recherche');
          if (i == 2) context.push('/favoris');
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Carte'),
          BottomNavigationBarItem(icon: Icon(Icons.route), label: 'Trajets'),
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Favoris'),
        ],
      ),
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texte, style: const TextStyle(fontSize: 12)),
    );
  }
}