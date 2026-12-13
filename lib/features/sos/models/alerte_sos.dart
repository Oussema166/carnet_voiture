
import 'dart:convert';

class AlerteSos {
  final String id;
  final String? vehiculeId;
  final DateTime dateHeure;
  final double? latitude;
  final double? longitude;
  final String declencheur;
  final List<String> contactsPrevenus;
  final String statut;

  const AlerteSos({
    required this.id,
    this.vehiculeId,
    required this.dateHeure,
    this.latitude,
    this.longitude,
    required this.declencheur,
    this.contactsPrevenus = const [],
    this.statut = 'envoyee',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vehiculeId': vehiculeId,
      'dateHeure': dateHeure.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'declencheur': declencheur,
      'contactsPrevenus': jsonEncode(contactsPrevenus),
      'statut': statut,
    };
  }

  factory AlerteSos.fromMap(Map<String, dynamic> map) {
    final contactsJson = map['contactsPrevenus'] as String? ?? '[]';

    return AlerteSos(
      id: map['id'] as String,
      vehiculeId: map['vehiculeId'] as String?,
      dateHeure: DateTime.parse(map['dateHeure'] as String),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      declencheur: map['declencheur'] as String,
      contactsPrevenus: List<String>.from(
        jsonDecode(contactsJson) as List,
      ),
      statut: map['statut'] as String? ?? 'envoyee',
    );
  }

  bool get estAnnulee => statut == 'annulee';

  bool get estEnvoyee => statut == 'envoyee';

  bool get aPositionGps => latitude != null && longitude != null;

  String? get lienGoogleMaps {
    if (!aPositionGps) return null;
    return 'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
  }
}
