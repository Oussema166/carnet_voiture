import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'tables.dart';

/// Base de données SQLite commune à toute l'application.
///
/// Utilisation dans un repository :
/// ```dart
/// final db = await AppDatabase.instance.database;
/// final lignes = await db.query(Tables.vehicule);
/// ```
///
/// Conventions de stockage (identiques pour tous les modules) :
/// - `id`            : TEXT, UUID v4  -> `const Uuid().v4()` (package uuid)
/// - dates           : TEXT ISO 8601  -> `DateTime.now().toIso8601String()`
/// - booléens        : INTEGER 0 / 1
/// - listes          : TEXT JSON      -> `jsonEncode([30, 7, 1, 0])`
/// - montants        : REAL, en dinars tunisiens (3 décimales)
/// - valeurs d'enum  : TEXT en minuscules (voir docs/schema-base.md)
///
/// ⚠️ Modifier le schéma = augmenter [version] ET ajouter la migration dans
/// [_onUpgrade]. Toujours via une Pull Request relue.
class AppDatabase {
  AppDatabase._();

  /// Instance unique à utiliser partout.
  static final AppDatabase instance = AppDatabase._();

  static const nomFichier = 'carnet_voiture.db';

  /// Version du schéma. À augmenter à chaque modification des tables.
  static const version = 2;

  Database? _db;

  /// Ouvre la base (et la crée au premier lancement).
  Future<Database> get database async => _db ??= await _ouvrir();

  Future<Database> _ouvrir() async {
    final chemin = join(await getDatabasesPath(), nomFichier);
    return openDatabase(
      chemin,
      version: options.version,
      onConfigure: options.onConfigure,
      onCreate: options.onCreate,
      onUpgrade: options.onUpgrade,
    );
  }

  /// Options d'ouverture (réutilisées par les tests).
  static final OpenDatabaseOptions options = OpenDatabaseOptions(
    version: version,
    onConfigure: _onConfigure,
    onCreate: _onCreate,
    onUpgrade: _onUpgrade,
  );

  Future<void> fermer() async {
    await _db?.close();
    _db = null;
  }

  /// Supprime la base du téléphone et la recrée vide (données préremplies
  /// comprises). Pratique pendant le développement uniquement.
  Future<void> reinitialiser() async {
    await fermer();
    await deleteDatabase(join(await getDatabasesPath(), nomFichier));
  }

  // ---------------------------------------------------------------------------

  static Future<void> _onConfigure(Database db) async {
    // Active les clés étrangères (désactivées par défaut dans SQLite) :
    // indispensable pour la suppression en cascade depuis Vehicule.
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();
    for (final sql in _schema) {
      batch.execute(sql);
    }
    _donneesInitiales(batch);
    await batch.commit(noResult: true);
  }

  static Future<void> _onUpgrade(
    Database db,
    int ancienne,
    int nouvelle,
  ) async {
    if (ancienne < 2) {
      await db.execute(
        "ALTER TABLE ${Tables.document} ADD COLUMN donneesExtraites TEXT NOT NULL DEFAULT '{}'",
      );
    }
    await db.update(
      Tables.parametres,
      {'versionSchema': nouvelle},
      where: 'id = 1',
    );
  }

  // ---------------------------------------------------------------------------
  // Schéma — 16 tables
  // ---------------------------------------------------------------------------

  static const _schema = <String>[
    // ===== Maram — Gestion des véhicules =====
    '''
    CREATE TABLE ${Tables.vehicule} (
      id                 TEXT PRIMARY KEY,
      nom                TEXT NOT NULL,
      marque             TEXT,
      modele             TEXT,
      immatriculation    TEXT NOT NULL UNIQUE,
      numeroChassis      TEXT,
      annee              INTEGER,
      carburant          TEXT,               -- essence | diesel | gpl | hybride | electrique
      puissanceFiscale   INTEGER,
      kilometrageActuel  INTEGER NOT NULL DEFAULT 0,
      photoChemin        TEXT,
      archive            INTEGER NOT NULL DEFAULT 0,
      dateCreation       TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE ${Tables.releveKilometrique} (
      id            TEXT PRIMARY KEY,
      vehiculeId    TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      date          TEXT NOT NULL,
      kilometrage   INTEGER NOT NULL,
      source        TEXT NOT NULL DEFAULT 'manuel'   -- manuel | photo | intervention
    )
    ''',

    // ===== Oussema — Entretien =====
    '''
    CREATE TABLE ${Tables.typeEcheance} (
      id                    TEXT PRIMARY KEY,
      code                  TEXT NOT NULL UNIQUE,     -- ASSURANCE, VIGNETTE, ...
      libelle               TEXT NOT NULL,
      categorie             TEXT NOT NULL,            -- administrative | mecanique
      intervalleMoisDefaut  INTEGER,
      intervalleKmDefaut    INTEGER
    )
    ''',
    '''
    CREATE TABLE ${Tables.echeance} (
      id              TEXT PRIMARY KEY,
      vehiculeId      TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      typeEcheanceId  TEXT NOT NULL REFERENCES ${Tables.typeEcheance}(id),
      dateEcheance    TEXT,
      kmEcheance      INTEGER,
      intervalleMois  INTEGER,
      intervalleKm    INTEGER,
      delaisRappel    TEXT NOT NULL DEFAULT '[30,7,1,0]',  -- liste JSON de jours
      statut          TEXT NOT NULL DEFAULT 'a_jour',      -- a_jour | bientot | en_retard | faite
      note            TEXT,
      googleEventId   TEXT
    )
    ''',
    '''
    CREATE TABLE ${Tables.intervention} (
      id           TEXT PRIMARY KEY,
      vehiculeId   TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      echeanceId   TEXT REFERENCES ${Tables.echeance}(id) ON DELETE SET NULL,
      date         TEXT NOT NULL,
      kilometrage  INTEGER,
      montant      REAL,
      prestataire  TEXT,
      note         TEXT
    )
    ''',

    // ===== Adem — Constat amiable =====
    '''
    CREATE TABLE ${Tables.constat} (
      id             TEXT PRIMARY KEY,
      vehiculeId     TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      dateHeure      TEXT NOT NULL,
      latitude       REAL,
      longitude      REAL,
      adresse        TEXT,
      blesses        INTEGER NOT NULL DEFAULT 0,
      circonstances  TEXT NOT NULL DEFAULT '[]',   -- liste JSON des cases cochées
      croquisChemin  TEXT,
      observations   TEXT,
      statut         TEXT NOT NULL DEFAULT 'brouillon'  -- brouillon | signe | envoye
    )
    ''',
    '''
    CREATE TABLE ${Tables.partieImpliquee} (
      id               TEXT PRIMARY KEY,
      constatId        TEXT NOT NULL REFERENCES ${Tables.constat}(id) ON DELETE CASCADE,
      role             TEXT NOT NULL,              -- A (utilisateur) | B (autre conducteur)
      nom              TEXT,
      telephone        TEXT,
      numeroPermis     TEXT,
      immatriculation  TEXT,
      assureur         TEXT,
      numeroPolice     TEXT,
      signatureChemin  TEXT
    )
    ''',
    '''
    CREATE TABLE ${Tables.photoConstat} (
      id           TEXT PRIMARY KEY,
      constatId    TEXT NOT NULL REFERENCES ${Tables.constat}(id) ON DELETE CASCADE,
      chemin       TEXT NOT NULL,
      description  TEXT,
      horodatage   TEXT NOT NULL
    )
    ''',

    // ===== Sinda — SOS et assistance =====
    '''
    CREATE TABLE ${Tables.contactUrgence} (
      id           TEXT PRIMARY KEY,
      nom          TEXT NOT NULL,
      telephone    TEXT NOT NULL,
      type         TEXT NOT NULL,     -- proche | depanneur | assurance_assistance | garage | officiel
      prioritaire  INTEGER NOT NULL DEFAULT 0,
      ordre        INTEGER NOT NULL DEFAULT 0,
      note         TEXT
    )
    ''',
    '''
    CREATE TABLE ${Tables.alerteSos} (
      id                TEXT PRIMARY KEY,
      vehiculeId        TEXT REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      dateHeure         TEXT NOT NULL,
      latitude          REAL,
      longitude         REAL,
      declencheur       TEXT NOT NULL,                 -- manuel | choc
      contactsPrevenus  TEXT NOT NULL DEFAULT '[]',    -- liste JSON d'id de ContactUrgence
      statut            TEXT NOT NULL DEFAULT 'envoyee' -- envoyee | annulee
    )
    ''',

    // ===== Arwa — Budget et dépenses =====
    '''
    CREATE TABLE ${Tables.depense} (
      id              TEXT PRIMARY KEY,
      vehiculeId      TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      categorie       TEXT NOT NULL,   -- carburant | entretien | assurance | vignette | visite | peage | parking | amende | lavage | autre
      montant         REAL NOT NULL,
      date            TEXT NOT NULL,
      interventionId  TEXT REFERENCES ${Tables.intervention}(id) ON DELETE SET NULL,
      ticketChemin    TEXT,
      note            TEXT
    )
    ''',
    '''
    CREATE TABLE ${Tables.pleinCarburant} (
      id            TEXT PRIMARY KEY,
      depenseId     TEXT NOT NULL UNIQUE REFERENCES ${Tables.depense}(id) ON DELETE CASCADE,
      litres        REAL NOT NULL,
      prixLitre     REAL,
      kilometrage   INTEGER,
      pleinComplet  INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE ${Tables.budget} (
      id                   TEXT PRIMARY KEY,
      vehiculeId           TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      annee                INTEGER NOT NULL,
      montantPrevu         REAL NOT NULL,
      montantParCategorie  TEXT NOT NULL DEFAULT '{}',  -- objet JSON {categorie: montant}
      UNIQUE (vehiculeId, annee)
    )
    ''',

    // ===== Ahmed — Documents =====
    '''
    CREATE TABLE ${Tables.document} (
      id               TEXT PRIMARY KEY,
      vehiculeId       TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      typeDocument     TEXT NOT NULL,   -- carte_grise | assurance | vignette | visite_technique | permis | facture | autre
      titre            TEXT NOT NULL,
      cheminsFichiers  TEXT NOT NULL DEFAULT '[]',   -- liste JSON de chemins
      dateExpiration   TEXT,
      echeanceId       TEXT REFERENCES ${Tables.echeance}(id) ON DELETE SET NULL,
      urlCloud         TEXT,
      dateAjout        TEXT NOT NULL,
      donneesExtraites TEXT NOT NULL DEFAULT '{}'
    )
    ''',
    '''
    CREATE TABLE ${Tables.partageCarnet} (
      id                   TEXT PRIMARY KEY,
      vehiculeId           TEXT NOT NULL REFERENCES ${Tables.vehicule}(id) ON DELETE CASCADE,
      codePartage          TEXT NOT NULL UNIQUE,
      dateCreation         TEXT NOT NULL,
      dateExpiration       TEXT,
      nombreConsultations  INTEGER NOT NULL DEFAULT 0
    )
    ''',

    // ===== Commun — Paramètres (une seule ligne, id = 1) =====
    '''
    CREATE TABLE ${Tables.parametres} (
      id                  INTEGER PRIMARY KEY CHECK (id = 1),
      langue              TEXT NOT NULL DEFAULT 'fr',       -- fr | ar
      theme               TEXT NOT NULL DEFAULT 'systeme',  -- clair | sombre | systeme
      heureNotifications  TEXT NOT NULL DEFAULT '09:00',
      codePin             TEXT,
      vehiculeActifId     TEXT REFERENCES ${Tables.vehicule}(id) ON DELETE SET NULL,
      versionSchema       INTEGER NOT NULL
    )
    ''',

    // ===== Index sur les clés étrangères (requêtes par véhicule plus rapides) =====
    'CREATE INDEX idx_releve_vehicule ON ${Tables.releveKilometrique}(vehiculeId, date)',
    'CREATE INDEX idx_echeance_vehicule ON ${Tables.echeance}(vehiculeId, statut)',
    'CREATE INDEX idx_intervention_vehicule ON ${Tables.intervention}(vehiculeId)',
    'CREATE INDEX idx_constat_vehicule ON ${Tables.constat}(vehiculeId)',
    'CREATE INDEX idx_partie_constat ON ${Tables.partieImpliquee}(constatId)',
    'CREATE INDEX idx_photo_constat ON ${Tables.photoConstat}(constatId)',
    'CREATE INDEX idx_alerte_vehicule ON ${Tables.alerteSos}(vehiculeId)',
    'CREATE INDEX idx_depense_vehicule ON ${Tables.depense}(vehiculeId, date)',
    'CREATE INDEX idx_document_vehicule ON ${Tables.document}(vehiculeId)',
  ];

  // ---------------------------------------------------------------------------
  // Données préremplies
  // ---------------------------------------------------------------------------

  static void _donneesInitiales(Batch batch) {
    // Catalogue des types d'échéance (Oussema). Les id sont fixes pour pouvoir
    // y faire référence dans le code : 'type_vidange', 'type_assurance', ...
    const types = [
      // code, libellé, catégorie, intervalle mois, intervalle km
      ['ASSURANCE', 'Assurance', 'administrative', 12, null],
      ['VIGNETTE', 'Vignette', 'administrative', 12, null],
      ['VISITE_TECHNIQUE', 'Visite technique', 'administrative', 12, null],
      ['VIDANGE', 'Vidange', 'mecanique', 12, 10000],
      ['PNEUS', 'Pneus', 'mecanique', 48, 40000],
      ['FREINS', 'Freins', 'mecanique', 24, 30000],
      ['BATTERIE', 'Batterie', 'mecanique', 48, null],
      ['DISTRIBUTION', 'Courroie de distribution', 'mecanique', 60, 100000],
      ['AUTRE', 'Autre', 'mecanique', null, null],
    ];
    for (final t in types) {
      batch.insert(Tables.typeEcheance, {
        'id': 'type_${(t[0] as String).toLowerCase()}',
        'code': t[0],
        'libelle': t[1],
        'categorie': t[2],
        'intervalleMoisDefaut': t[3],
        'intervalleKmDefaut': t[4],
      });
    }

    // Numéros d'urgence officiels en Tunisie (Sinda).
    const officiels = [
      ['Protection civile', '198'],
      ['Police', '197'],
      ['SAMU', '190'],
      ['Garde nationale', '193'],
    ];
    for (var i = 0; i < officiels.length; i++) {
      batch.insert(Tables.contactUrgence, {
        'id': 'officiel_${officiels[i][1]}',
        'nom': officiels[i][0],
        'telephone': officiels[i][1],
        'type': 'officiel',
        'prioritaire': 0,
        'ordre': i,
      });
    }

    // Paramètres par défaut (Maram).
    batch.insert(Tables.parametres, {'id': 1, 'versionSchema': version});
  }
}
