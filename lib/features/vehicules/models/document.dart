import 'dart:convert';

import '../logic/enums.dart';

class DocumentVehicule {
  const DocumentVehicule({
    required this.id,
    required this.vehiculeId,
    required this.typeDocument,
    required this.titre,
    required this.cheminsFichiers,
    required this.dateAjout,
    this.dateExpiration,
    this.echeanceId,
    this.urlCloud,
  });

  final String id;
  final String vehiculeId;
  final DocumentType typeDocument;
  final String titre;
  final List<String> cheminsFichiers;
  final DateTime? dateExpiration;
  final String? echeanceId;
  final String? urlCloud;
  final DateTime dateAjout;

  factory DocumentVehicule.fromMap(Map<String, Object?> m) => DocumentVehicule(
        id: m['id'] as String,
        vehiculeId: m['vehiculeId'] as String,
        typeDocument: DocumentTypeX.fromStorage(
          m['typeDocument'] as String? ?? 'autre',
        ),
        titre: m['titre'] as String,
        cheminsFichiers: _decodePaths(m['cheminsFichiers'] as String?),
        dateExpiration: _parseDate(m['dateExpiration'] as String?),
        echeanceId: m['echeanceId'] as String?,
        urlCloud: m['urlCloud'] as String?,
        dateAjout: DateTime.parse(m['dateAjout'] as String),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'vehiculeId': vehiculeId,
        'typeDocument': typeDocument.storage,
        'titre': titre,
        'cheminsFichiers': jsonEncode(cheminsFichiers),
        'dateExpiration': dateExpiration?.toIso8601String().substring(0, 10),
        'echeanceId': echeanceId,
        'urlCloud': urlCloud,
        'dateAjout': dateAjout.toIso8601String(),
      };

  DocumentVehicule copyWithPaths(List<String> paths) => DocumentVehicule(
        id: id,
        vehiculeId: vehiculeId,
        typeDocument: typeDocument,
        titre: titre,
        cheminsFichiers: paths,
        dateExpiration: dateExpiration,
        echeanceId: echeanceId,
        urlCloud: urlCloud,
        dateAjout: dateAjout,
      );

  DocumentVehicule copyWithTitle(String title) => DocumentVehicule(
        id: id,
        vehiculeId: vehiculeId,
        typeDocument: typeDocument,
        titre: title,
        cheminsFichiers: cheminsFichiers,
        dateExpiration: dateExpiration,
        echeanceId: echeanceId,
        urlCloud: urlCloud,
        dateAjout: dateAjout,
      );

  DocumentVehicule copyWithDetails({
    required String title,
    required DocumentType type,
    required DateTime? expiration,
  }) =>
      DocumentVehicule(
        id: id,
        vehiculeId: vehiculeId,
        typeDocument: type,
        titre: title,
        cheminsFichiers: cheminsFichiers,
        dateExpiration: expiration,
        echeanceId: echeanceId,
        urlCloud: urlCloud,
        dateAjout: dateAjout,
      );

  static DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static List<String> _decodePaths(String? value) {
    if (value == null || value.isEmpty) return const [];
    final decoded = jsonDecode(value);
    return decoded is List
        ? decoded.whereType<String>().toList(growable: false)
        : const [];
  }
}
