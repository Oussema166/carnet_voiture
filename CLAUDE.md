# Contexte du projet « Carnet de la voiture » — pour Claude

> **Comment utiliser ce fichier**
> - **Claude Code** : rien à faire, ce fichier est lu automatiquement.
> - **Claude sur claude.ai (gratuit ou non)** : copiez TOUT ce fichier au début d'une nouvelle
>   conversation, puis écrivez par exemple : « Je suis Sinda, je travaille sur le module SOS.
>   Aide-moi à faire le CRUD de ContactUrgence. »
>   Si vous avez accès aux **Projets**, mettez ce fichier dans les connaissances du projet
>   (« Project knowledge ») pour ne pas le recoller à chaque fois.
> - Ce fichier ne contient pas tout le code : quand Claude a besoin d'un fichier, copiez-lui son contenu.

---

## Instructions pour Claude

Tu aides un membre d'une équipe de 6 étudiants qui développe une application **Flutter** (Android)
en **8 semaines**. Respecte ces règles :

1. **Réponds en français**, avec des explications simples et du code complet prêt à copier.
2. **Flutter 3.24.4 / Dart 3.5.4** : n'utilise que des API disponibles dans ces versions
   (ex. `color.withOpacity(0.1)` et non `withValues`). Les packages ajoutés doivent être
   compatibles Dart 3.5 ; propose la commande `flutter pub add <package>`.
3. **La base de données existe déjà** (16 tables, schéma ci-dessous). **Ne crée jamais de
   table** et ne propose pas de `CREATE TABLE`. Utilise `AppDatabase.instance.database` et les
   constantes `Tables.xxx`. Pour changer le schéma, explique qu'il faut une migration
   (`AppDatabase.version` + `_onUpgrade`) validée par l'équipe.
4. Le développeur code **uniquement dans son dossier** `lib/features/<module>/`. Ne modifie pas
   les fichiers des autres modules ; pour un besoin commun, propose d'en parler à l'équipe.
5. Suis les **conventions** et l'**architecture** décrites ici (modèle + repository + écrans,
   `StatefulWidget` + `setState`, pas de Provider/Bloc/Riverpod sans accord de l'équipe).
   Le module **Entretien** est l'exemple de référence.
6. Les **clés d'API ne vont jamais dans le code** ni sur Git : fichier `.env` (ignoré par Git).
7. Chaque module doit **fonctionner sans internet** (l'API externe est un plus) et gérer les
   erreurs réseau sans planter.
8. Propose des **tests unitaires** pour la logique (livrable obligatoire).
9. Textes de l'interface en français. Montants en dinars tunisiens (DT, 3 décimales).
10. Si tu ne connais pas le contenu d'un fichier du projet, **demande-le** au lieu de l'inventer.

---

## Le projet

Application mobile pour gérer tout ce qui concerne sa voiture : véhicules, entretien, constat
amiable, SOS, budget et documents. Utilisable hors ligne (SQLite sur le téléphone).

Dépôt : https://github.com/Oussema166/carnet_voiture (branche de travail : `develop`)

| Développeur | Module | Dossier | Tables | Fonctionnalité avancée | API externe |
|---|---|---|---|---|---|
| Maram | Véhicules + socle commun | `vehicules/` + `lib/core/` | Vehicule, ReleveKilometrique, Parametres | Lecture du compteur par photo (ML Kit) + estimation du km/jour sur 90 jours | NHTSA vPIC (décodage VIN, gratuit, sans clé) |
| Oussema | Entretien | `entretien/` | TypeEcheance, Echeance, Intervention | Rappels intelligents (notifications J-30/J-7/J-1/J), échéance suivante auto | Google Calendar |
| Adem | Constat amiable | `constat/` | Constat, PartieImpliquee, PhotoConstat | Assistant en 5 étapes, croquis au doigt, double signature, PDF | OpenStreetMap Nominatim (adresse ; 1 req/s, User-Agent obligatoire) |
| Sinda | SOS et assistance | `sos/` | ContactUrgence, AlerteSOS | Bouton SOS (SMS + position GPS), détection de choc (accéléromètre, compte à rebours 30 s) | Google Places (ou Overpass OSM, gratuit) |
| Arwa | Budget et dépenses | `budget/` | Depense, PleinCarburant, Budget | Prévision du budget annuel, consommation L/100 km (alerte si +15 %), graphiques | ML Kit Text Recognition (lecture des tickets) |
| Ahmed | Documents | `documents/` | Document, PartageCarnet | Mode contrôle routier (plein écran), carnet de revente PDF + QR code | Firebase Storage + Auth |

### Planning
| Semaine | Objectif |
|---|---|
| 1 | Fondations (fait : projet, Git, base de données) |
| 2–3 | CRUD de sa table principale (liste, ajout, modification, suppression) |
| 4–5 | Fonctionnalité avancée |
| 6 | API externe, avec repli hors ligne |
| 7 | Intégration : liens entre modules |
| 8 | Tests, corrections, démo |

**Livrables de chaque développeur** : CRUD fonctionnel avec écrans, fonctionnalité avancée,
API externe avec gestion des erreurs, tests unitaires, courte documentation (`README.md` dans
son dossier).

---

## Technique

- Flutter **3.24.4**, Dart **3.5.4**, Android (Gradle 8.10.2, AGP 8.7.3, Kotlin 1.9.24, JDK 17 ou 21).
- Packages déjà installés : `sqflite ^2.4.1`, `path ^1.9.0`, `uuid ^4.7.0` ;
  en test : `sqflite_common_ffi` (base SQLite en mémoire sur PC).
- Package Dart : `carnet_voiture` (imports : `package:carnet_voiture/...`).

### Arborescence
```
lib/
  main.dart                     Accueil TEMPORAIRE listant les 6 modules
  core/database/
    app_database.dart           Création de la base (16 tables + données initiales)
    tables.dart                 Constantes des noms de tables : Tables.vehicule, ...
  features/
    vehicules/  entretien/  constat/  sos/  budget/  documents/
test/
  helpers/base_memoire.dart     ouvrirBaseDeTest(), insererVehicule()
  core/app_database_test.dart
  features/entretien/           Exemple de tests (logique, repository, écran)
docs/
  GUIDE_DEMARRAGE.md            Installation et workflow Git
  schema-base.md                Schéma détaillé + diagramme
```

### Organisation d'un module (comme Entretien)
```
lib/features/<module>/
  models/      classes Dart avec toMap() / fromMap()
  logic/       règles métier PURES (sans base ni Flutter) -> faciles à tester
  data/        <module>_repository.dart : toutes les requêtes SQL
  screens/     écrans (StatefulWidget + setState)
  widgets/     petits composants
  README.md    documentation du module
```

---

## Base de données (SQLite, déjà créée)

### Conventions
| Donnée | Type SQLite | En Dart |
|---|---|---|
| Identifiant `id` | TEXT (UUID v4) | `const Uuid().v4()` |
| Date seule | TEXT `2027-03-12` | voir `dateVersTexte()` / `DateTime.parse()` |
| Date-heure | TEXT ISO 8601 | `d.toIso8601String()` / `DateTime.parse()` |
| Booléen | INTEGER 0/1 | `b ? 1 : 0` / `ligne['x'] == 1` |
| Liste / objet | TEXT JSON | `jsonEncode()` / `jsonDecode()` |
| Montant | REAL (DT) | `double` ; lire avec `(m['montant'] as num?)?.toDouble()` |
| Enum | TEXT minuscules sans accent | `'en_retard'`, `'carburant'` |

- Clés étrangères **activées** : toutes les tables sont reliées à `Vehicule` par `vehiculeId`
  avec `ON DELETE CASCADE` (supprimer un véhicule supprime toutes ses données).
- Index sur les `vehiculeId`.

### Les 16 tables (colonnes ; `*` = obligatoire ; FK = clé étrangère)

**Maram**
- `Vehicule` : id*, nom*, marque, modele, immatriculation* (unique), numeroChassis, annee,
  carburant (`essence|diesel|gpl|hybride|electrique`), puissanceFiscale, kilometrageActuel*
  (défaut 0), photoChemin, archive* (0/1), dateCreation*
- `ReleveKilometrique` : id*, vehiculeId* FK, date*, kilometrage*, source* (`manuel|photo|intervention`)
- `Parametres` (une seule ligne, id = 1) : langue (`fr|ar`), theme (`clair|sombre|systeme`),
  heureNotifications (`09:00`), codePin, vehiculeActifId FK, versionSchema

**Oussema**
- `TypeEcheance` : id*, code* (unique), libelle*, categorie* (`administrative|mecanique`),
  intervalleMoisDefaut, intervalleKmDefaut
- `Echeance` : id*, vehiculeId* FK, typeEcheanceId* FK, dateEcheance, kmEcheance,
  intervalleMois, intervalleKm, delaisRappel* (JSON, défaut `[30,7,1,0]`),
  statut* (`a_jour|bientot|en_retard|faite`), note, googleEventId
- `Intervention` : id*, vehiculeId* FK, echeanceId FK (SET NULL), date*, kilometrage, montant,
  prestataire, note

**Adem**
- `Constat` : id*, vehiculeId* FK, dateHeure*, latitude, longitude, adresse, blesses* (0/1),
  circonstances* (JSON, défaut `[]`), croquisChemin, observations,
  statut* (`brouillon|signe|envoye`)
- `PartieImpliquee` : id*, constatId* FK, role* (`A` = utilisateur, `B` = autre conducteur),
  nom, telephone, numeroPermis, immatriculation, assureur, numeroPolice, signatureChemin
- `PhotoConstat` : id*, constatId* FK, chemin*, description, horodatage*

**Sinda**
- `ContactUrgence` : id*, nom*, telephone*,
  type* (`proche|depanneur|assurance_assistance|garage|officiel`), prioritaire* (0/1),
  ordre* (défaut 0), note
- `AlerteSOS` : id*, vehiculeId FK, dateHeure*, latitude, longitude, declencheur* (`manuel|choc`),
  contactsPrevenus* (JSON d'id), statut* (`envoyee|annulee`)

**Arwa**
- `Depense` : id*, vehiculeId* FK,
  categorie* (`carburant|entretien|assurance|vignette|visite|peage|parking|amende|lavage|autre`),
  montant*, date*, interventionId FK (SET NULL), ticketChemin, note
- `PleinCarburant` : id*, depenseId* FK (unique), litres*, prixLitre, kilometrage, pleinComplet* (0/1, défaut 1)
- `Budget` : id*, vehiculeId* FK, annee*, montantPrevu*, montantParCategorie* (JSON objet) ;
  unique (vehiculeId, annee)

**Ahmed**
- `Document` : id*, vehiculeId* FK,
  typeDocument* (`carte_grise|assurance|vignette|visite_technique|permis|facture|autre`),
  titre*, cheminsFichiers* (JSON liste), dateExpiration, echeanceId FK (SET NULL), urlCloud, dateAjout*
- `PartageCarnet` : id*, vehiculeId* FK, codePartage* (unique), dateCreation*, dateExpiration,
  nombreConsultations* (défaut 0)

### Données déjà présentes au premier lancement
- `TypeEcheance` : id `type_assurance`, `type_vignette`, `type_visite_technique`, `type_vidange`,
  `type_pneus`, `type_freins`, `type_batterie`, `type_distribution`, `type_autre`.
- `ContactUrgence` : Protection civile 198, Police 197, SAMU 190, Garde nationale 193
  (id `officiel_198`…, type `officiel`).
- `Parametres` : ligne id = 1 (langue `fr`, thème `systeme`).

---

## Modèles de code à suivre

### Modèle
```dart
class ContactUrgence {
  const ContactUrgence({required this.id, required this.nom, required this.telephone,
      required this.type, this.prioritaire = false});
  final String id, nom, telephone, type;
  final bool prioritaire;

  Map<String, Object?> toMap() => {
        'id': id, 'nom': nom, 'telephone': telephone, 'type': type,
        'prioritaire': prioritaire ? 1 : 0,
      };

  factory ContactUrgence.fromMap(Map<String, Object?> m) => ContactUrgence(
        id: m['id'] as String, nom: m['nom'] as String,
        telephone: m['telephone'] as String, type: m['type'] as String,
        prioritaire: m['prioritaire'] == 1,
      );
}
```

### Repository (base injectable pour les tests)
```dart
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';

class ContactUrgenceRepository {
  ContactUrgenceRepository({Future<Database> Function()? ouvrirBase})
      : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database);
  final Future<Database> Function() _ouvrirBase;

  Future<List<ContactUrgence>> tous() async {
    final db = await _ouvrirBase();
    final lignes = await db.query(Tables.contactUrgence, orderBy: 'ordre');
    return lignes.map(ContactUrgence.fromMap).toList();
  }

  Future<ContactUrgence> ajouter(String nom, String telephone, String type) async {
    final db = await _ouvrirBase();
    final c = ContactUrgence(id: const Uuid().v4(), nom: nom, telephone: telephone, type: type);
    await db.insert(Tables.contactUrgence, c.toMap());
    return c;
  }

  Future<void> modifier(ContactUrgence c) async {
    final db = await _ouvrirBase();
    await db.update(Tables.contactUrgence, c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    await db.delete(Tables.contactUrgence, where: 'id = ?', whereArgs: [id]);
  }
}
```
Plusieurs écritures liées → `db.transaction((txn) async { ... })`.

### Test de repository
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../helpers/base_memoire.dart';   // depuis test/features/<module>/

void main() {
  late Database db;
  late ContactUrgenceRepository repo;
  setUp(() async {
    db = await ouvrirBaseDeTest();                 // base vide en mémoire, vrai schéma
    repo = ContactUrgenceRepository(ouvrirBase: () async => db);
    await insererVehicule(db, id: 'v1', kilometrage: 50000); // si besoin d'un véhicule
  });
  tearDown(() => db.close());

  test('ajouter puis lister', () async {
    await repo.ajouter('Papa', '+216 20 000 000', 'proche');
    expect(await repo.tous(), hasLength(5)); // 4 numéros officiels + 1
  });
}
```
⚠️ Les fichiers d'aide dans `test/` ne doivent **pas** finir par `_test.dart`.

### Brancher son écran dans l'accueil temporaire (`lib/main.dart`)
Dans la liste `AccueilTemporaire.modules`, remplacer `null` par l'écran du module :
```dart
('SOS et assistance', 'Sinda', Icons.sos_outlined, () => const ContactsScreen()),
```

### Tester sans le module Véhicules
L'écran Entretien propose, en mode debug, un bouton « Créer un véhicule de démo ». Les autres
modules peuvent réutiliser `EntretienRepository().creerVehiculeDeDemo()` (temporaire, sera
supprimé à l'intégration).

---

## Module de référence : Entretien (Oussema) — terminé pour l'étape CRUD

Fichiers : `models/echeance.dart` (+ enum `StatutEcheance`), `models/type_echeance.dart`,
`models/intervention.dart` (+ `VehiculeResume`), `logic/dates.dart`, `logic/echeance_logic.dart`,
`data/entretien_repository.dart`, `screens/echeances_screen.dart`, `screens/echeance_form_screen.dart`,
`screens/cloture_screen.dart`, `screens/interventions_screen.dart`, `widgets/statut_badge.dart`.

Fonctions utilisables par les autres modules (`EntretienRepository`) :
- `echeances({String? vehiculeId, StatutEcheance? statut})` → échéances à venir (utile à Arwa pour la prévision du budget)
- `creer({vehiculeId, typeEcheanceId, dateEcheance, kmEcheance, intervalleMois, intervalleKm, delaisRappel, note})` (utile à Ahmed : document avec date d'expiration → échéance)
- `interventions({String? vehiculeId})` → historique (utile à Ahmed pour le carnet de revente)
- `vehicules()`, `typesEcheance()`, `cloturer(...)`, `modifier(...)`, `supprimer(id)`

Fonctions utilitaires réutilisables (`logic/`) : `dateVersTexte`, `formatDate` (12/03/2027),
`ajouterMois`, `joursEntre`, `formatKm` (85 000 km), `formatMontant` (60,500 DT).

---

## Liens entre modules (intégration en semaine 7)

| Qui fournit | À qui | Quoi |
|---|---|---|
| Maram | Tous | Véhicule actif, `VehiculeRepository`, kilométrage actuel |
| Maram | Oussema | Estimation de la date des échéances kilométriques |
| Oussema | Arwa | Intervention terminée → création automatique d'une Dépense |
| Oussema | Arwa | Échéances à venir pour la prévision du budget |
| Ahmed | Oussema | Document avec date d'expiration → proposition d'échéance |
| Oussema, Arwa | Ahmed | Historique d'entretien et dépenses pour le carnet de revente |
| Ahmed | Adem | Attestation d'assurance pour préremplir le constat |
| Sinda | Adem | Raccourci « Faire le constat » après une alerte SOS |

En attendant l'intégration, lire directement les tables des autres en **lecture seule** est
accepté ; ne pas écrire dans les tables d'un autre module sans son accord.

---

## Workflow Git

- `main` = version stable (démo) ; `develop` = intégration ; une branche par développeur :
  `feature/vehicules`, `feature/entretien`, `feature/constat`, `feature/sos`, `feature/budget`,
  `feature/documents`.
- `main` et `develop` sont protégées : pas de push direct, on passe par une **Pull Request**
  vers `develop` (la fusion ne nécessite pas d'approbation, mais une relecture est conseillée).
- Avant de travailler : `git pull origin develop`. Petits commits, petites PR fréquentes.
- Après un `flutter pub add`, commiter `pubspec.yaml` **et** `pubspec.lock`.
- Vérifier avant chaque PR : `flutter analyze` (aucune erreur) et `flutter test` (tout passe).
