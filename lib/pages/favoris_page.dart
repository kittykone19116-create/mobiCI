import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/favoris_data.dart';
import '../theme.dart';

class FavorisPage extends StatelessWidget {
  const FavorisPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Trajets favoris'),
      ),
      body: favoris.isEmpty
          ? const Center(child: Text('Aucun trajet favori pour le moment.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final f in favoris)
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.star,
                        color: CouleursMobiCI.orange,
                      ),
                      title: Text('${f.depart.nom} → ${f.destination.nom}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        '/resultats',
                        extra: (f.depart, f.destination),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}