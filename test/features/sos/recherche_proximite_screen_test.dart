
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:carnet_voiture/features/sos/models/lieu_proche.dart';
import 'package:carnet_voiture/features/sos/screens/recherche_proximite_screen.dart';
import 'package:carnet_voiture/features/sos/services/recherche_proximite_service.dart';

class FauxRechercheProximiteService extends RechercheProximiteService {
  FauxRechercheProximiteService({
    this.lieux = const [],
    this.erreur = false,
  }) : super(
    client: MockClient((request) async {
      return http.Response('{}', 200);
    }),
  );

  final List<LieuProche> lieux;
  final bool erreur;

  @override
  Future<List<LieuProche>> rechercherAutourDeMoi({
    int rayonMetres = RechercheProximiteService.rayonParDefaut,
  }) async {
    if (erreur) {
      throw Exception('Erreur de recherche');
    }

    return lieux;
  }

  @override
  void fermer() {}
}

LieuProche creerLieu({
  required String id,
  required String nom,
  required String categorie,
  required double distance,
}) {
  return LieuProche(
    id: id,
    nom: nom,
    categorie: categorie,
    latitude: 36.8065,
    longitude: 10.1815,
    distanceMetres: distance,
    adresse: 'Tunis',
  );
}

void main() {
  group('RechercheProximiteScreen', () {
    testWidgets(
      'Afficher le message initial',
          (tester) async {
        final service = FauxRechercheProximiteService();

        await tester.pumpWidget(
          MaterialApp(
            home: RechercheProximiteScreen(service: service),
          ),
        );

        expect(find.textContaining('Rechercher'), findsWidgets);
        expect(find.textContaining('autour'), findsWidgets);
      },
    );

    testWidgets(
      'Afficher les établissements après recherche',
          (tester) async {
        final service = FauxRechercheProximiteService(
          lieux: [
            creerLieu(
              id: '1',
              nom: 'Garage Test',
              categorie: 'Garage',
              distance: 500,
            ),
            creerLieu(
              id: '2',
              nom: 'Hopital Test',
              categorie: 'Hôpital',
              distance: 1200,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RechercheProximiteScreen(service: service),
          ),
        );

        await tester.tap(find.textContaining('Rechercher').first);
        await tester.pumpAndSettle();

        expect(find.text('Garage Test'), findsOneWidget);
        expect(find.text('Hopital Test'), findsOneWidget);

        // Le mot apparaît dans le filtre et dans la catégorie du résultat.
        expect(find.text('Garage'), findsWidgets);
        expect(find.text('Hôpital'), findsWidgets);

        expect(
          find.text('2 établissement(s) trouvé(s)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Filtrer les résultats par catégorie',
          (tester) async {
        final service = FauxRechercheProximiteService(
          lieux: [
            creerLieu(
              id: '1',
              nom: 'Garage Test',
              categorie: 'Garage',
              distance: 500,
            ),
            creerLieu(
              id: '2',
              nom: 'Hopital Test',
              categorie: 'Hôpital',
              distance: 1200,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: RechercheProximiteScreen(service: service),
          ),
        );

        await tester.tap(find.textContaining('Rechercher').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Garage').first);
        await tester.pumpAndSettle();

        expect(find.text('Garage Test'), findsOneWidget);
        expect(find.text('Hopital Test'), findsNothing);

        expect(
          find.text('1 établissement(s) trouvé(s)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Afficher un message si aucun établissement n’est trouvé',
          (tester) async {
        final service = FauxRechercheProximiteService();

        await tester.pumpWidget(
          MaterialApp(
            home: RechercheProximiteScreen(service: service),
          ),
        );

        await tester.tap(find.textContaining('Rechercher').first);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Aucun établissement trouvé'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Afficher une erreur et permettre de réessayer',
          (tester) async {
        final service = FauxRechercheProximiteService(erreur: true);

        await tester.pumpWidget(
          MaterialApp(
            home: RechercheProximiteScreen(service: service),
          ),
        );

        await tester.tap(find.textContaining('Rechercher').first);
        await tester.pumpAndSettle();

        expect(find.textContaining('Erreur'), findsWidgets);
        expect(find.textContaining('Réessayer'), findsOneWidget);
      },
    );
  });
}
