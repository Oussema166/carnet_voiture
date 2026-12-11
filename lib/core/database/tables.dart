/// Noms des tables de la base SQLite.
///
/// Utilisez toujours ces constantes plutôt que d'écrire le nom à la main :
///   db.query(Tables.vehicule)
class Tables {
  Tables._();

  // Maram — Gestion des véhicules
  static const vehicule = 'Vehicule';
  static const releveKilometrique = 'ReleveKilometrique';

  // Oussema — Entretien
  static const typeEcheance = 'TypeEcheance';
  static const echeance = 'Echeance';
  static const intervention = 'Intervention';

  // Adem — Constat amiable
  static const constat = 'Constat';
  static const partieImpliquee = 'PartieImpliquee';
  static const photoConstat = 'PhotoConstat';

  // Sinda — SOS et assistance
  static const contactUrgence = 'ContactUrgence';
  static const alerteSos = 'AlerteSOS';

  // Arwa — Budget et dépenses
  static const depense = 'Depense';
  static const pleinCarburant = 'PleinCarburant';
  static const budget = 'Budget';

  // Ahmed — Documents
  static const document = 'Document';
  static const partageCarnet = 'PartageCarnet';

  // Commun (géré par Maram)
  static const parametres = 'Parametres';

  /// Les 16 tables, dans l'ordre de création.
  static const toutes = [
    vehicule,
    releveKilometrique,
    typeEcheance,
    echeance,
    intervention,
    constat,
    partieImpliquee,
    photoConstat,
    contactUrgence,
    alerteSos,
    depense,
    pleinCarburant,
    budget,
    document,
    partageCarnet,
    parametres,
  ];
}
