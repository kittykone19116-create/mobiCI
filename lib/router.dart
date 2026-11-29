import 'package:go_router/go_router.dart';
import 'pages/accueil_carte_page.dart';
import 'pages/detail_trajet_page.dart';
import 'pages/introuvable_page.dart';
import 'pages/recherche_itineraire_page.dart';
import 'pages/resultats_itineraire_page.dart';
import 'pages/signaler_page.dart';

// Identifiants de trajets connus (données fictives)
const _trajetsConnus = {'t1', 't2'};

final GoRouter routeur = GoRouter(
  initialLocation: '/',
  errorBuilder: (context, state) => const IntrouvablePage(),
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const AccueilCartePage(),
    ),
    GoRoute(
      path: '/recherche',
      builder: (context, state) => const RechercheItinerairePage(),
    ),
    GoRoute(
      path: '/resultats',
      builder: (context, state) => ResultatsItinerairePage(
        onChoisir: () => context.push('/trajet/t1'),
      ),
    ),
    GoRoute(
      path: '/trajet/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'];
        if (id == null || !_trajetsConnus.contains(id)) {
          return const IntrouvablePage();
        }
        return const DetailTrajetPage();
      },
    ),
    GoRoute(
      path: '/signaler',
      builder: (context, state) => const SignalerPage(),
    ),
  ],
);