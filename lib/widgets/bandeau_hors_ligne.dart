import 'package:flutter/material.dart';
import '../services/connexion_service.dart';
import '../theme.dart';

// Bandeau « Hors-ligne · données du … », visible seulement sans réseau
class BandeauHorsLigne extends StatelessWidget {
  const BandeauHorsLigne({
    super.key,
    this.margin = const EdgeInsets.fromLTRB(16, 12, 16, 0),
  });

  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnexionService.enLigne,
      builder: (context, enLigne, _) {
        if (enLigne) return const SizedBox.shrink();
        return ValueListenableBuilder<DateTime?>(
          valueListenable: ConnexionService.derniereMiseAJour,
          builder: (context, date, _) => Container(
            width: double.infinity,
            margin: margin,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CouleursMobiCI.avertissement,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              date == null
                  ? 'Hors-ligne · aucune donnée enregistrée'
                  : 'Hors-ligne · données du ${ConnexionService.formater(date)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF7A5A00),
              ),
            ),
          ),
        );
      },
    );
  }
}