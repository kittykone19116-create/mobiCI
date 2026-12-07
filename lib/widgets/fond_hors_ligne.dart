import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../data/lieux_data.dart';
import '../services/fond_carte_service.dart';

// Carte dessinée par l'appli, placée SOUS les tuiles d'internet :
// sans réseau, c'est elle qu'on voit
class FondHorsLigne extends StatelessWidget {
  const FondHorsLigne({super.key});

  @override
  Widget build(BuildContext context) {
    final zoom = MapCamera.of(context).zoom;
    return Stack(
      fit: StackFit.expand,
      children: [
        ...FondCarteService.couches(zoom),
        if (zoom >= 10)
          MarkerLayer(
            markers: [
              for (final lieu in lieuxAbidjan)
                Marker(
                  point: lieu.position,
                  width: 120,
                  height: 38,
                  child: _Nom(texte: lieu.nom),
                ),
            ],
          ),
      ],
    );
  }
}

class _Nom extends StatelessWidget {
  const _Nom({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            texte,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}