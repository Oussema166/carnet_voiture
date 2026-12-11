# Module Entretien — Oussema

Gestion des échéances du véhicule, administratives (assurance, vignette, visite technique) et
mécaniques (vidange, pneus, freins…), et historique des interventions.

## Tables
`TypeEcheance` (catalogue prérempli), `Echeance`, `Intervention`. Voir `docs/schema-base.md`.

## Organisation

| Fichier | Rôle |
|---|---|
| `models/` | `Echeance` (+ enum `StatutEcheance`), `TypeEcheance`, `Intervention`, `VehiculeResume` |
| `logic/echeance_logic.dart` | Règles métier pures (sans base) : statut, échéance suivante, affichage |
| `logic/dates.dart` | Calculs de dates (ajout de mois fin de mois / bissextile, jours restants) |
| `data/entretien_repository.dart` | Toutes les requêtes SQL du module |
| `screens/echeances_screen.dart` | Liste par statut + filtres véhicule / statut (écran principal) |
| `screens/echeance_form_screen.dart` | Création depuis un modèle / modification |
| `screens/cloture_screen.dart` | « Marquer comme faite » |
| `screens/interventions_screen.dart` | Historique des interventions |

## Règles métier

- **Statut** (recalculé à chaque affichage et enregistré en base) :
  - *En retard* : date dépassée **ou** kilométrage atteint ;
  - *Bientôt* : 30 jours ou moins **ou** 1 000 km ou moins avant la limite ;
  - *À jour* : sinon ; *Faite* : clôturée (définitif).
  Le premier seuil atteint (date ou km) l'emporte.
- Une échéance doit avoir **au moins** une date limite ou un kilométrage limite.
- **Clôture** (en une transaction) : crée une `Intervention`, passe l'échéance à *Faite* et, si elle
  est récurrente, crée **automatiquement l'échéance suivante** :
  - date = date limite prévue + intervalle (ou date de l'intervention si pas de date prévue) ;
  - km = km relevé à l'intervention + intervalle (ou km limite prévu si non relevé).
- Supprimer une échéance conserve ses interventions dans l'historique.

## Avancement

- [x] CRUD Echeance + catalogue TypeEcheance + Intervention
- [x] Statuts, filtres par statut et par véhicule, clôture avec échéance suivante
- [x] Tests unitaires (`test/features/entretien/`)
- [ ] Notifications locales J-30 / J-7 / J-1 / J, reprogrammées au redémarrage (semaines 4–5)
- [ ] Ouvrir l'échéance en touchant la notification (semaines 4–5)
- [ ] Estimation de la date des échéances km avec le rythme de Maram (semaines 4–5)
- [ ] Synchronisation Google Calendar, désactivable (semaine 6)
- [ ] Intégration (semaine 7) : Dépense automatique pour Arwa, relevé km pour Maram,
      `VehiculeRepository` de Maram à la place de `vehicules()`, suppression du véhicule de démo
