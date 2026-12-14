
# Carnet de la voiture

Application Flutter (Android / iOS) pour gérer le carnet de la voiture : véhicules, entretien, constat amiable, SOS, budget et documents.

> **Nouveau dans l'équipe ? Commencez ici → [docs/GUIDE_DEMARRAGE.md](docs/GUIDE_DEMARRAGE.md)**
>
> Base de données (16 tables déjà créées) → [docs/schema-base.md](docs/schema-base.md)
>
> Vous utilisez Claude ? Donnez-lui le contexte du projet → [CLAUDE.md](CLAUDE.md)

## Versions à utiliser (identiques pour toute l'équipe)

| Outil | Version |
|---|---|
| Flutter | **3.24.4** (stable), Dart 3.5.4 |
| JDK | 17 ou 21 (celui d'Android Studio convient) |
| Gradle | 8.10.2 (téléchargé automatiquement par le wrapper) |
| Android Gradle Plugin | 8.7.3 |
| Kotlin | 1.9.24 |

Vérifier sa version : `flutter --version`.
Si vous avez une autre version de Flutter, deux options :
- `flutter downgrade` / `flutter upgrade` pour passer à 3.24.4, ou
- utiliser [FVM](https://fvm.app) : `fvm install` puis `fvm flutter ...` (le fichier `.fvmrc` fixe la version).

## Première installation

```bash
git clone <URL_DU_REPO>
cd carnet_voiture
git checkout develop
flutter pub get
cp .env.example .env      # puis remplir les clés d'API reçues en privé
flutter doctor            # tout doit être vert pour Android
flutter run
```

Dans Android Studio : **File > Open** puis choisir le dossier `carnet_voiture` (pas le sous-dossier `android`).

## Organisation du code

```
lib/
  core/                 socle commun (base SQLite, navigation, traduction) — Maram
  features/
    vehicules/          Maram
    entretien/          Oussema
    constat/            Adem
    sos/                Sinda
    budget/             Arwa
    documents/          Ahmed
```

## Règles Git

- `main` : version stable (démo). On ne pousse jamais directement dessus.
- `develop` : branche d'intégration.
- Une branche par développeur : `feature/<module>` (ex. `feature/entretien`), créée depuis `develop`.
- Fusion dans `develop` par **Pull Request**, après relecture par un autre membre.
- Avant de commencer à travailler : `git pull origin develop` puis le fusionner dans sa branche.
- Les clés d'API ne sont **jamais** commitées (`.env`, `google-services.json` sont ignorés).
