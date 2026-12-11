/// Modèle d'échéance (catalogue prérempli : assurance, vidange, ...).
class TypeEcheance {
  const TypeEcheance({
    required this.id,
    required this.code,
    required this.libelle,
    required this.categorie,
    this.intervalleMoisDefaut,
    this.intervalleKmDefaut,
  });

  final String id;
  final String code;
  final String libelle;

  /// `administrative` (assurance, vignette, visite) ou `mecanique`.
  final String categorie;
  final int? intervalleMoisDefaut;
  final int? intervalleKmDefaut;

  bool get estAdministrative => categorie == 'administrative';

  factory TypeEcheance.fromMap(Map<String, Object?> m) => TypeEcheance(
        id: m['id'] as String,
        code: m['code'] as String,
        libelle: m['libelle'] as String,
        categorie: m['categorie'] as String,
        intervalleMoisDefaut: m['intervalleMoisDefaut'] as int?,
        intervalleKmDefaut: m['intervalleKmDefaut'] as int?,
      );
}
