import 'package:flutter/material.dart';
import '../services/voix_service.dart';

class BoutonVoix extends StatelessWidget {
  const BoutonVoix({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: VoixService.active,
      builder: (context, active, _) => IconButton(
        tooltip:
            active ? 'Couper la lecture vocale' : 'Activer la lecture vocale',
        icon: Icon(active ? Icons.volume_up : Icons.volume_off),
        onPressed: () async {
          await VoixService.basculer();
          if (!context.mounted) return;
          if (VoixService.active.value && !VoixService.voixFrancaiseDisponible) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Voix française non installée sur ce téléphone : '
                  'installez-la dans les réglages de synthèse vocale.',
                ),
              ),
            );
          }
        },
      ),
    );
  }
}