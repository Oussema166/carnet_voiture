enum FuelType { essence, diesel, gpl, hybride, electrique }

extension FuelTypeX on FuelType {
  String get storage => switch (this) {
        FuelType.essence => 'essence',
        FuelType.diesel => 'diesel',
        FuelType.gpl => 'gpl',
        FuelType.hybride => 'hybride',
        FuelType.electrique => 'electrique',
      };

  String get label => switch (this) {
        FuelType.essence => 'Essence',
        FuelType.diesel => 'Diesel',
        FuelType.gpl => 'GPL',
        FuelType.hybride => 'Hybride',
        FuelType.electrique => 'Électrique',
      };

  static FuelType? fromStorage(String? value) {
    if (value == null) return null;
    final normalized = value.trim().toLowerCase();
    for (final v in FuelType.values) {
      if (v.storage == normalized || v.label.toLowerCase() == normalized) {
        return v;
      }
    }
    return null;
  }
}

enum MileageSource { manuel, photo, intervention }

extension MileageSourceX on MileageSource {
  String get storage => name;
  static MileageSource fromStorage(String value) => MileageSource.values
      .firstWhere((e) => e.name == value, orElse: () => MileageSource.manuel);
}

enum DocumentType {
  carteGrise,
  assurance,
  vignette,
  visiteTechnique,
  permis,
  facture,
  autre,
}

extension DocumentTypeX on DocumentType {
  String get label => switch (this) {
        DocumentType.carteGrise => 'Carte grise',
        DocumentType.assurance => 'Assurance',
        DocumentType.vignette => 'Vignette',
        DocumentType.visiteTechnique => 'Visite technique',
        DocumentType.permis => 'Permis',
        DocumentType.facture => 'Facture',
        DocumentType.autre => 'Autre',
      };

  String get storage => switch (this) {
        DocumentType.carteGrise => 'carte_grise',
        DocumentType.assurance => 'assurance',
        DocumentType.vignette => 'vignette',
        DocumentType.visiteTechnique => 'visite_technique',
        DocumentType.permis => 'permis',
        DocumentType.facture => 'facture',
        DocumentType.autre => 'autre',
      };

  static DocumentType fromStorage(String value) => DocumentType.values
      .firstWhere((e) => e.storage == value, orElse: () => DocumentType.autre);
}

enum AppLanguage { fr, ar }

enum AppTheme { light, dark, system }
