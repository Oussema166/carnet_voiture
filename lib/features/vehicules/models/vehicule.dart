import '../logic/enums.dart';

class Vehicule {
  const Vehicule({
    required this.id,
    required this.nom,
    required this.immatriculation,
    required this.kilometrageActuel,
    required this.dateCreation,
    this.marque,
    this.modele,
    this.numeroChassis,
    this.annee,
    this.carburant,
    this.puissanceFiscale,
    this.photoChemin,
    this.archive = false,
  });

  final String id;
  final String nom;
  final String? marque;
  final String? modele;
  final String immatriculation;
  final String? numeroChassis;
  final int? annee;
  final FuelType? carburant;
  final int? puissanceFiscale;
  final int kilometrageActuel;
  final String? photoChemin;
  final bool archive;
  final DateTime dateCreation;

  factory Vehicule.fromMap(Map<String, Object?> m) => Vehicule(
        id: m['id'] as String,
        nom: m['nom'] as String,
        marque: m['marque'] as String?,
        modele: m['modele'] as String?,
        immatriculation: m['immatriculation'] as String,
        numeroChassis: m['numeroChassis'] as String?,
        annee: m['annee'] as int?,
        carburant: FuelTypeX.fromStorage(m['carburant'] as String?),
        puissanceFiscale: m['puissanceFiscale'] as int?,
        kilometrageActuel: (m['kilometrageActuel'] as int?) ?? 0,
        photoChemin: m['photoChemin'] as String?,
        archive: m['archive'] == 1,
        dateCreation: DateTime.parse(m['dateCreation'] as String),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'nom': nom,
        'marque': marque,
        'modele': modele,
        'immatriculation': immatriculation,
        'numeroChassis': numeroChassis,
        'annee': annee,
        'carburant': carburant?.storage,
        'puissanceFiscale': puissanceFiscale,
        'kilometrageActuel': kilometrageActuel,
        'photoChemin': photoChemin,
        'archive': archive ? 1 : 0,
        'dateCreation': dateCreation.toIso8601String(),
      };

  Vehicule copyWith({
    String? nom,
    String? marque,
    String? modele,
    String? immatriculation,
    String? numeroChassis,
    int? annee,
    FuelType? carburant,
    int? puissanceFiscale,
    int? kilometrageActuel,
    String? photoChemin,
    bool? archive,
  }) =>
      Vehicule(
        id: id,
        nom: nom ?? this.nom,
        marque: marque ?? this.marque,
        modele: modele ?? this.modele,
        immatriculation: immatriculation ?? this.immatriculation,
        numeroChassis: numeroChassis ?? this.numeroChassis,
        annee: annee ?? this.annee,
        carburant: carburant ?? this.carburant,
        puissanceFiscale: puissanceFiscale ?? this.puissanceFiscale,
        kilometrageActuel: kilometrageActuel ?? this.kilometrageActuel,
        photoChemin: photoChemin ?? this.photoChemin,
        archive: archive ?? this.archive,
        dateCreation: dateCreation,
      );
}
