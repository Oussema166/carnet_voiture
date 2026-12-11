/// Travail réalisé, créé quand une échéance est marquée « Faite ».
class Intervention {
  const Intervention({
    required this.id,
    required this.vehiculeId,
    required this.date,
    this.echeanceId,
    this.kilometrage,
    this.montant,
    this.prestataire,
    this.note,
    this.typeLibelle,
    this.vehiculeNom,
  });

  final String id;
  final String vehiculeId;
  final String? echeanceId;
  final DateTime date;
  final int? kilometrage;

  /// En dinars tunisiens.
  final double? montant;
  final String? prestataire;
  final String? note;

  /// Pour l'affichage (jointures), non stockés dans la table Intervention.
  final String? typeLibelle;
  final String? vehiculeNom;

  factory Intervention.fromMap(Map<String, Object?> m) => Intervention(
        id: m['id'] as String,
        vehiculeId: m['vehiculeId'] as String,
        echeanceId: m['echeanceId'] as String?,
        date: DateTime.parse(m['date'] as String),
        kilometrage: m['kilometrage'] as int?,
        montant: (m['montant'] as num?)?.toDouble(),
        prestataire: m['prestataire'] as String?,
        note: m['note'] as String?,
        typeLibelle: m['typeLibelle'] as String?,
        vehiculeNom: m['vehiculeNom'] as String?,
      );
}

/// Infos minimales d'un véhicule utiles au module Entretien.
/// (Sera remplacé par le VehiculeRepository de Maram à l'intégration.)
class VehiculeResume {
  const VehiculeResume({
    required this.id,
    required this.nom,
    required this.immatriculation,
    required this.kilometrageActuel,
  });

  final String id;
  final String nom;
  final String immatriculation;
  final int kilometrageActuel;

  factory VehiculeResume.fromMap(Map<String, Object?> m) => VehiculeResume(
        id: m['id'] as String,
        nom: m['nom'] as String,
        immatriculation: m['immatriculation'] as String,
        kilometrageActuel: m['kilometrageActuel'] as int,
      );
}
