# Schéma de la base de données

La base SQLite est créée automatiquement au premier lancement de l'app par
`lib/core/database/app_database.dart`. **Personne ne crée ses tables lui-même** :
elles existent déjà, il suffit de les utiliser.

## Diagramme

```mermaid
erDiagram
    Vehicule ||--o{ ReleveKilometrique : "relevés"
    Vehicule ||--o{ Echeance : "échéances"
    TypeEcheance ||--o{ Echeance : "type"
    Vehicule ||--o{ Intervention : ""
    Echeance |o--o{ Intervention : "clôture"
    Vehicule ||--o{ Constat : ""
    Constat ||--o{ PartieImpliquee : ""
    Constat ||--o{ PhotoConstat : ""
    Vehicule |o--o{ AlerteSOS : ""
    Vehicule ||--o{ Depense : ""
    Intervention |o--o{ Depense : "coût"
    Depense ||--o| PleinCarburant : "si carburant"
    Vehicule ||--o{ Budget : "1 par année"
    Vehicule ||--o{ Document : ""
    Echeance |o--o{ Document : "expiration"
    Vehicule ||--o{ PartageCarnet : ""
    Vehicule |o--o| Parametres : "véhicule actif"

    Vehicule {
        TEXT id PK
        TEXT nom
        TEXT immatriculation UK
        TEXT numeroChassis
        INTEGER kilometrageActuel
        INTEGER archive
    }
    Echeance {
        TEXT id PK
        TEXT vehiculeId FK
        TEXT typeEcheanceId FK
        TEXT dateEcheance
        INTEGER kmEcheance
        TEXT statut
    }
    Depense {
        TEXT id PK
        TEXT vehiculeId FK
        TEXT categorie
        REAL montant
        TEXT interventionId FK
    }
    Constat {
        TEXT id PK
        TEXT vehiculeId FK
        TEXT dateHeure
        TEXT statut
    }
    Document {
        TEXT id PK
        TEXT vehiculeId FK
        TEXT typeDocument
        TEXT echeanceId FK
        TEXT donneesExtraites "JSON OCR corrigé"
    }
```

**Supprimer un véhicule supprime automatiquement** toutes ses données dans les
autres tables (`ON DELETE CASCADE`).

## Tables par développeur

| Développeur | Tables | Dossier |
|---|---|---|
| Maram | `Vehicule`, `ReleveKilometrique`, `Parametres` | `lib/features/vehicules` |
| Oussema | `TypeEcheance`, `Echeance`, `Intervention` | `lib/features/entretien` |
| Adem | `Constat`, `PartieImpliquee`, `PhotoConstat` | `lib/features/constat` |
| Sinda | `ContactUrgence`, `AlerteSOS` | `lib/features/sos` |
| Arwa | `Depense`, `PleinCarburant`, `Budget` | `lib/features/budget` |
| Ahmed | `Document`, `PartageCarnet` | `lib/features/documents` |

Le détail de chaque colonne est dans `lib/core/database/app_database.dart`
(un commentaire à côté de chaque colonne indique les valeurs possibles).
La version actuelle du schéma est **2**. La migration ajoute les données OCR
corrigées aux documents existants sans supprimer leur contenu.

## Conventions (les mêmes pour tout le monde)

| Donnée | Type SQLite | En Dart |
|---|---|---|
| Identifiant | `TEXT` (UUID) | `const Uuid().v4()` |
| Date / date-heure | `TEXT` ISO 8601 | `date.toIso8601String()` / `DateTime.parse(...)` |
| Booléen | `INTEGER` 0 ou 1 | `valeur ? 1 : 0` / `ligne['archive'] == 1` |
| Liste ou objet | `TEXT` JSON | `jsonEncode(liste)` / `jsonDecode(texte)` |
| Montant (DT) | `REAL` | `double` |
| Valeur d'enum | `TEXT` minuscules sans accent | `'en_retard'`, `'carburant'`… |

## Valeurs des enums

| Table.colonne | Valeurs |
|---|---|
| `Vehicule.carburant` | `essence`, `diesel`, `gpl`, `hybride`, `electrique` |
| `ReleveKilometrique.source` | `manuel`, `photo`, `intervention` |
| `TypeEcheance.categorie` | `administrative`, `mecanique` |
| `Echeance.statut` | `a_jour`, `bientot`, `en_retard`, `faite` |
| `Constat.statut` | `brouillon`, `signe`, `envoye` |
| `PartieImpliquee.role` | `A` (utilisateur), `B` (autre conducteur) |
| `ContactUrgence.type` | `proche`, `depanneur`, `assurance_assistance`, `garage`, `officiel` |
| `AlerteSOS.declencheur` | `manuel`, `choc` |
| `AlerteSOS.statut` | `envoyee`, `annulee` |
| `Depense.categorie` | `carburant`, `entretien`, `assurance`, `vignette`, `visite`, `peage`, `parking`, `amende`, `lavage`, `autre` |
| `Document.typeDocument` | `carte_grise`, `assurance`, `vignette`, `visite_technique`, `permis`, `facture`, `autre` |
| `Parametres.langue` | `fr`, `ar` |
| `Parametres.theme` | `clair`, `sombre`, `systeme` |

## Données déjà présentes au premier lancement

- **TypeEcheance** : id fixes `type_assurance`, `type_vignette`, `type_visite_technique`,
  `type_vidange`, `type_pneus`, `type_freins`, `type_batterie`, `type_distribution`, `type_autre`.
- **ContactUrgence** : Protection civile 198, Police 197, SAMU 190, Garde nationale 193
  (id `officiel_198`, etc., type `officiel`).
- **Parametres** : une seule ligne (`id = 1`), langue `fr`, thème `systeme`.

## Modifier le schéma

1. Augmenter `AppDatabase.version` (ex. 1 → 2).
2. Ajouter la modification dans `_onUpgrade` (ex. `ALTER TABLE ... ADD COLUMN ...`)
   **et** dans la création de la table (pour les nouvelles installations).
3. Faire une Pull Request et prévenir l'équipe.

Pendant le développement, si votre base locale est dans un état bizarre :
désinstallez l'app de l'émulateur, ou appelez `AppDatabase.instance.reinitialiser()`.
