import 'dart:convert';

import 'package:http/http.dart' as http;

import '../logic/enums.dart';

class VinDecodeResult {
  const VinDecodeResult({
    this.marque,
    this.modele,
    this.annee,
    this.carburant,
    this.engineInfo,
  });

  final String? marque;
  final String? modele;
  final int? annee;
  final FuelType? carburant;
  final String? engineInfo;

  bool get hasPrefilledData =>
      (marque?.isNotEmpty ?? false) ||
      (modele?.isNotEmpty ?? false) ||
      annee != null ||
      carburant != null;

  static VinDecodeResult parseJson(Map<String, dynamic> json) {
    final results = json['Results'];
    if (results is! List) return const VinDecodeResult();
    String? value(String name) {
      for (final raw in results) {
        if (raw is Map &&
            raw['Variable'] == name &&
            raw['Value'] is String &&
            (raw['Value'] as String).trim().isNotEmpty) {
          return (raw['Value'] as String).trim();
        }
      }
      return null;
    }

    final yearText = value('Model Year');
    final fuelText = value('Fuel Type - Primary');
    FuelType? fuel;
    if (fuelText != null) {
      final f = fuelText.toLowerCase();
      fuel = f.contains('electric')
          ? FuelType.electrique
          : f.contains('hybrid')
              ? FuelType.hybride
              : f.contains('diesel')
                  ? FuelType.diesel
                  : f.contains('propane') || f.contains('gpl')
                      ? FuelType.gpl
                      : f.contains('gasoline') ||
                              f.contains('gas') ||
                              f.contains('petrol')
                          ? FuelType.essence
                          : null;
    }
    final engine = [
      value('Engine Configuration'),
      value('Displacement (L)'),
      value('Engine Power (kW)'),
    ].whereType<String>().join(' · ');
    return VinDecodeResult(
      marque: value('Make'),
      modele: value('Model'),
      annee: int.tryParse(yearText ?? ''),
      carburant: fuel,
      engineInfo: engine.isEmpty ? null : engine,
    );
  }
}

class VinService {
  VinService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  void dispose() => _client.close();

  static bool validVin(String vin) {
    final v = vin.trim().toUpperCase();
    if (v.length != 17) return false;
    return RegExp(r'^[A-HJ-NPR-Z0-9]{17}$').hasMatch(v);
  }

  Future<VinDecodeResult?> decode(String vin) async {
    if (!validVin(vin)) return null;
    try {
      final uri = Uri.parse(
        'https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVin/${vin.trim().toUpperCase()}?format=json',
      );
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) return null;
      return VinDecodeResult.parseJson(json);
    } catch (_) {
      return null;
    }
  }
}
