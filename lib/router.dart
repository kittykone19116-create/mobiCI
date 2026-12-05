import 'package:go_router/go_router.dart';
import 'data/lieux_data.dart';
import 'models/itineraire.dart';
import 'pages/accueil_carte_page.dart';
import 'pages/detail_trajet_page.dart';
import 'pages/favoris_page.dart';
import 'pages/introuvable_page.dart';
import 'pages/recherche_itineraire_page.dart';
import 'pages/resultats_itineraire_page.dart';
import 'pages/signaler_page.dart';
import 'pages/suivi_trajet_page.dart';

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
      path: '/favoris',
      builder: (context, state) => const FavorisPage(),
    ),
    GoRoute(
      path: '/resultats',
      builder: (context, state) {
        final lieux = state.extra as (Lieu, Lieu)?;
        if (lieux == null) return const IntrouvablePage();
        return ResultatsItinerairePage(depart: lieux.$1, arrivee: lieux.$2);
      },
    ),
    GoRoute(
      path: '/trajet/:id',
      builder: (context, state) {
        final itineraire = state.extra as Itineraire?;
        if (itineraire == null) return const IntrouvablePage();
        return DetailTrajetPage(itineraire: itineraire);
      },
    ),
    GoRoute(
      path: '/suivi',
      builder: (context, state) {
        final itineraire = state.extra as Itineraire?;
        if (itineraire == null) return const IntrouvablePage();
        return SuiviTrajetPage(itineraire: itineraire);
      },
    ),
    GoRoute(
      path: '/signaler',
      builder: (context, state) => const SignalerPage(),
    ),
  ],
);