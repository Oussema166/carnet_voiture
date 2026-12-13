
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:carnet_voiture/features/sos/services/localisation_service.dart';
import 'package:carnet_voiture/features/sos/services/recherche_proximite_service.dart';

class FausseLocalisationService extends LocalisationService {
  FausseLocalisationService(this.position);

  final Position? position;

  @override
  Future<Position?> obtenirPosition() async => position;
}

Position creerPosition() {
  return Position(
    latitude: 36.8,
    longitude: 10.18,
    timestamp: DateTime(2026, 12, 12),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 1,
  );
}

void main() {
  group('RechercheProximiteService', () {
    test('Trouver les garages, dépanneurs et hôpitaux', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 1,
                'lat': 36.801,
                'lon': 10.18,
                'tags': {
                  'name': 'Garage Test',
                  'shop': 'car_repair',
                },
              },
              {
                'type': 'node',
                'id': 2,
                'lat': 36.802,
                'lon': 10.18,
                'tags': {
                  'name': 'Depannage Test',
                  'service': 'vehicle_towing',
                },
              },
              {
                'type': 'way',
                'id': 3,
                'center': {
                  'lat': 36.803,
                  'lon': 10.18,
                },
                'tags': {
                  'name': 'Hopital Test',
                  'amenity': 'hospital',
                },
              },
            ],
          }),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final service = RechercheProximiteService(
        client: client,
        localisationService:
        FausseLocalisationService(creerPosition()),
      );

      final resultats = await service.rechercherAutourPosition(
        position: creerPosition(),
      );

      expect(resultats.length, 3);
      expect(resultats[0].nom, 'Garage Test');
      expect(resultats[0].categorie, 'Garage');
      expect(resultats[1].categorie, 'Dépanneur');
      expect(resultats[2].categorie, 'Hôpital');

      service.fermer();
    });

    test('Trier les établissements du plus proche au plus loin', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 1,
                'lat': 36.81,
                'lon': 10.18,
                'tags': {
                  'name': 'Garage Loin',
                  'shop': 'car_repair',
                },
              },
              {
                'type': 'node',
                'id': 2,
                'lat': 36.801,
                'lon': 10.18,
                'tags': {
                  'name': 'Garage Proche',
                  'shop': 'car_repair',
                },
              },
            ],
          }),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final service = RechercheProximiteService(
        client: client,
      );

      final resultats = await service.rechercherAutourPosition(
        position: creerPosition(),
      );

      expect(resultats.length, 2);
      expect(resultats.first.nom, 'Garage Proche');
      expect(resultats.last.nom, 'Garage Loin');
      expect(
        resultats.first.distanceMetres,
        lessThan(resultats.last.distanceMetres),
      );

      service.fermer();
    });

    test('Éliminer les établissements en double', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 10,
                'lat': 36.801,
                'lon': 10.18,
                'tags': {
                  'name': 'Garage Unique',
                  'shop': 'car_repair',
                },
              },
              {
                'type': 'node',
                'id': 10,
                'lat': 36.801,
                'lon': 10.18,
                'tags': {
                  'name': 'Garage Unique',
                  'shop': 'car_repair',
                },
              },
            ],
          }),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final service = RechercheProximiteService(
        client: client,
      );

      final resultats = await service.rechercherAutourPosition(
        position: creerPosition(),
      );

      expect(resultats.length, 1);
      expect(resultats.first.nom, 'Garage Unique');

      service.fermer();
    });

    test('Ignorer les éléments sans coordonnées', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 1,
                'tags': {
                  'name': 'Garage sans position',
                  'shop': 'car_repair',
                },
              },
            ],
          }),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
          },
        );
      });

      final service = RechercheProximiteService(
        client: client,
      );

      final resultats = await service.rechercherAutourPosition(
        position: creerPosition(),
      );

      expect(resultats, isEmpty);

      service.fermer();
    });

    test('Refuser un rayon nul ou négatif', () async {
      final client = MockClient((request) async {
        return http.Response('{}', 200);
      });

      final service = RechercheProximiteService(
        client: client,
      );

      expect(
            () => service.rechercherAutourPosition(
          position: creerPosition(),
          rayonMetres: 0,
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
            () => service.rechercherAutourPosition(
          position: creerPosition(),
          rayonMetres: -100,
        ),
        throwsA(isA<ArgumentError>()),
      );

      service.fermer();
    });

    test('Gérer une erreur du serveur OpenStreetMap', () async {
      final client = MockClient((request) async {
        return http.Response('Erreur serveur', 500);
      });

      final service = RechercheProximiteService(
        client: client,
      );

      expect(
            () => service.rechercherAutourPosition(
          position: creerPosition(),
        ),
        throwsA(isA<Exception>()),
      );

      service.fermer();
    });

    test('Signaler une position GPS indisponible', () async {
      final client = MockClient((request) async {
        return http.Response('{}', 200);
      });

      final service = RechercheProximiteService(
        client: client,
        localisationService: FausseLocalisationService(null),
      );

      expect(
            () => service.rechercherAutourDeMoi(),
        throwsA(isA<Exception>()),
      );

      service.fermer();
    });
  });
}
