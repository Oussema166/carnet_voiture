
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

import '../models/lieu_proche.dart';
import 'localisation_service.dart';

class RechercheProximiteService {
  RechercheProximiteService({
    http.Client? client,
    LocalisationService? localisationService,
  })  : _client = client ?? http.Client(),
        _localisationService =
            localisationService ?? LocalisationService();

  final http.Client _client;
  final LocalisationService _localisationService;

  static const int rayonParDefaut = 5000;

  /// Recherche les garages, dépanneurs et hôpitaux
  /// autour de la position GPS actuelle.
  Future<List<LieuProche>> rechercherAutourDeMoi({
    int rayonMetres = rayonParDefaut,
  }) async {
    final position = await _localisationService.obtenirPosition();

    if (position == null) {
      throw Exception(
        'Impossible de récupérer votre position GPS.',
      );
    }

    return rechercherAutourPosition(
      position: position,
      rayonMetres: rayonMetres,
    );
  }

  /// Recherche les lieux autour d'une position donnée.
  Future<List<LieuProche>> rechercherAutourPosition({
    required Position position,
    int rayonMetres = rayonParDefaut,
  }) async {
    if (rayonMetres <= 0) {
      throw ArgumentError('Le rayon doit être positif.');
    }

    final lat = position.latitude;
    final lon = position.longitude;

    final requete = '''
[out:json][timeout:30];
(
  nwr(around:$rayonMetres,$lat,$lon)["shop"="car_repair"];
  nwr(around:$rayonMetres,$lat,$lon)["amenity"="car_repair"];
  nwr(around:$rayonMetres,$lat,$lon)["craft"="car_repair"];
  nwr(around:$rayonMetres,$lat,$lon)["shop"="tyres"];

  nwr(around:$rayonMetres,$lat,$lon)["service"="vehicle_towing"];
  nwr(around:$rayonMetres,$lat,$lon)["emergency"="road_rescue"];

  nwr(around:$rayonMetres,$lat,$lon)["amenity"="hospital"];
  nwr(around:$rayonMetres,$lat,$lon)["healthcare"="hospital"];
);
out center tags;
''';

    final uri = Uri.https(
      'overpass-api.de',
      '/api/interpreter',
    );

    final response = await _client
        .post(
      uri,
      headers: {
        'Accept': 'application/json',
      },
      body: {
        'data': requete,
      },
    )
        .timeout(const Duration(seconds: 40));

    if (response.statusCode != 200) {
      throw Exception(
        'Erreur du service OpenStreetMap '
            '(${response.statusCode}). Réessayez plus tard.',
      );
    }

    final donnees = jsonDecode(
      utf8.decode(response.bodyBytes),
    ) as Map<String, dynamic>;

    final elements = donnees['elements'] as List<dynamic>? ?? [];

    final lieux = <LieuProche>[];

    for (final element in elements) {
      final tags = element['tags'] as Map<String, dynamic>? ?? {};

      final coordonnees = element['center'] ??
          {
            'lat': element['lat'],
            'lon': element['lon'],
          };

      final latitude = (coordonnees['lat'] as num?)?.toDouble();
      final longitude = (coordonnees['lon'] as num?)?.toDouble();

      if (latitude == null || longitude == null) {
        continue;
      }

      final categorie = _determinerCategorie(tags);

      if (categorie == null) {
        continue;
      }

      final distance = Geolocator.distanceBetween(
        lat,
        lon,
        latitude,
        longitude,
      );

      final nom = tags['name']?.toString() ??
          tags['brand']?.toString() ??
          tags['operator']?.toString() ??
          categorie;

      final rue = tags['addr:street']?.toString();
      final numero = tags['addr:housenumber']?.toString();
      final ville = tags['addr:city']?.toString();

      final adresse = [
        if (numero != null) numero,
        if (rue != null) rue,
        if (ville != null) ville,
      ].join(', ');

      lieux.add(
        LieuProche(
          id: '${element['type']}_${element['id']}',
          nom: nom,
          categorie: categorie,
          latitude: latitude,
          longitude: longitude,
          distanceMetres: distance,
          adresse: adresse.isEmpty ? null : adresse,
        ),
      );
    }

    // Éliminer les doublons et trier par distance.
    final uniques = <String, LieuProche>{};

    for (final lieu in lieux) {
      uniques.putIfAbsent(lieu.id, () => lieu);
    }

    final resultat = uniques.values.toList()
      ..sort(
            (a, b) => a.distanceMetres.compareTo(b.distanceMetres),
      );

    return resultat;
  }

  String? _determinerCategorie(Map<String, dynamic> tags) {
    if (tags['amenity'] == 'hospital' ||
        tags['healthcare'] == 'hospital') {
      return 'Hôpital';
    }

    if (tags['service'] == 'vehicle_towing' ||
        tags['emergency'] == 'road_rescue') {
      return 'Dépanneur';
    }

    if (tags['shop'] == 'car_repair' ||
        tags['amenity'] == 'car_repair' ||
        tags['craft'] == 'car_repair' ||
        tags['shop'] == 'tyres') {
      return 'Garage';
    }

    return null;
  }

  void fermer() {
    _client.close();
  }
}
