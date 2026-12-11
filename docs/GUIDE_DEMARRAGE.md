# Guide de démarrage — pour chaque membre de l'équipe

Suivez les étapes dans l'ordre. Comptez environ 1 h la première fois (surtout des téléchargements).

---

## Étape 0 — Rejoindre le dépôt GitHub

1. Créez un compte sur https://github.com/signup (si vous n'en avez pas).
2. Envoyez votre **nom d'utilisateur GitHub** à Oussema.
3. Vous recevez un e-mail « Oussema166 invited you to collaborate » : cliquez sur **Accept invitation**
   (ou allez sur https://github.com/Oussema166/carnet_voiture/invitations). Le lien expire après 7 jours.

---

## Étape 1 — Installer les outils (une seule fois)

Toute l'équipe utilise **la même version de Flutter : 3.24.4**. C'est ce qui garantit que le projet
compile pareil sur toutes les machines.

### 1.1 Git
- Windows : https://git-scm.com/download/win (options par défaut).
- macOS : `xcode-select --install`.
- Puis, dans un terminal :
  ```bash
  git config --global user.name "Prénom Nom"
  git config --global user.email "adresse-de-votre-compte-github@exemple.com"
  ```

### 1.2 Android Studio
- https://developer.android.com/studio → installer avec les options par défaut.
- Au premier lancement, laissez-le télécharger le SDK Android.
- **Settings → Plugins** → installez **Flutter** (installe aussi Dart) → redémarrez.
- **Tools → SDK Manager → SDK Tools** → cochez **Android SDK Command-line Tools** → Apply.

### 1.3 Flutter 3.24.4
Vérifiez d'abord si vous l'avez déjà : `flutter --version`.

- **Pas de Flutter installé** : téléchargez exactement la **3.24.4 (stable)** sur
  https://docs.flutter.dev/release/archive, dézippez-la dans `C:\dev\flutter` (Windows, **pas** dans
  `Program Files`) ou `~/development/flutter` (macOS), puis ajoutez le dossier `flutter\bin` au `PATH`.
- **Une autre version est installée** :
  ```bash
  cd <dossier de flutter>
  git fetch --tags
  git checkout 3.24.4
  flutter --version     # doit afficher 3.24.4
  ```
  (Ou utilisez [FVM](https://fvm.app) : le projet contient un fichier `.fvmrc`.)

### 1.4 Vérifier
```bash
flutter doctor --android-licenses   # répondre "y" à tout
flutter doctor
```
Les lignes **Flutter**, **Android toolchain** et **Android Studio** doivent être cochées ✓.
(Les lignes Chrome, Visual Studio ou Xcode ne sont pas nécessaires.)

---

## Étape 2 — Récupérer le projet

```bash
cd Desktop                       # ou le dossier de votre choix
git clone https://github.com/Oussema166/carnet_voiture.git
cd carnet_voiture
git checkout develop
flutter pub get
```

Ou depuis Android Studio : **File → New → Project from Version Control**, collez l'URL
`https://github.com/Oussema166/carnet_voiture.git`.

> La première connexion à GitHub ouvre une fenêtre de connexion dans le navigateur : acceptez.

---

## Étape 3 — Lancer l'application

1. Android Studio → **File → Open** → choisissez le dossier **`carnet_voiture`** (pas `android`).
2. **Device Manager** (icône de téléphone à droite) → **Create Virtual Device** → Pixel 7, API 34 →
   démarrez l'émulateur. Ou branchez votre téléphone avec le **débogage USB** activé.
3. Bouton **▶ Run** (ou `flutter run` dans le terminal).

Le premier lancement est long (5 à 10 min : Gradle télécharge tout). Les suivants sont rapides.

Vérifiez aussi que les tests passent : `flutter test`.

---

## Étape 4 — Créer VOTRE branche

On ne travaille **jamais** directement sur `main` ou `develop` (elles sont protégées, GitHub refusera).

```bash
git checkout develop
git pull
git checkout -b feature/<votre-module>
git push -u origin feature/<votre-module>
```

| Membre | Branche | Dossier où coder |
|---|---|---|
| Maram | `feature/vehicules` | `lib/features/vehicules/` (+ `lib/core/`) |
| Oussema | `feature/entretien` | `lib/features/entretien/` |
| Adem | `feature/constat` | `lib/features/constat/` |
| Sinda | `feature/sos` | `lib/features/sos/` |
| Arwa | `feature/budget` | `lib/features/budget/` |
| Ahmed | `feature/documents` | `lib/features/documents/` |

---

## Étape 5 — Commencer à coder

### La base de données est déjà prête
Les **16 tables existent déjà**. Ne les recréez pas. Lisez **[docs/schema-base.md](schema-base.md)** :
vous y trouverez vos tables, les types, et les valeurs possibles de chaque colonne.

### Organisation conseillée dans votre dossier
```
lib/features/<module>/
  models/        classes Dart (ex. echeance.dart) avec toMap() / fromMap()
  data/          repository : les requêtes SQL (insert, query, update, delete)
  screens/       les écrans (liste, formulaire, détail)
  widgets/       les petits composants réutilisés
```

### Exemple complet : modèle + CRUD
Exemple avec `ContactUrgence` ; adaptez-le à votre table.

`lib/features/sos/models/contact_urgence.dart`
```dart
class ContactUrgence {
  final String id;
  final String nom;
  final String telephone;
  final String type;        // proche | depanneur | assurance_assistance | garage | officiel
  final bool prioritaire;

  ContactUrgence({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.type,
    this.prioritaire = false,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'nom': nom,
        'telephone': telephone,
        'type': type,
        'prioritaire': prioritaire ? 1 : 0,
      };

  factory ContactUrgence.fromMap(Map<String, Object?> m) => ContactUrgence(
        id: m['id'] as String,
        nom: m['nom'] as String,
        telephone: m['telephone'] as String,
        type: m['type'] as String,
        prioritaire: m['prioritaire'] == 1,
      );
}
```

`lib/features/sos/data/contact_urgence_repository.dart`
```dart
import 'package:carnet_voiture/core/database/app_database.dart';
import 'package:carnet_voiture/core/database/tables.dart';
import 'package:uuid/uuid.dart';

import '../models/contact_urgence.dart';

class ContactUrgenceRepository {
  Future<List<ContactUrgence>> tous() async {
    final db = await AppDatabase.instance.database;
    final lignes = await db.query(Tables.contactUrgence, orderBy: 'ordre');
    return lignes.map(ContactUrgence.fromMap).toList();
  }

  Future<void> ajouter(String nom, String telephone, String type) async {
    final db = await AppDatabase.instance.database;
    final c = ContactUrgence(
        id: const Uuid().v4(), nom: nom, telephone: telephone, type: type);
    await db.insert(Tables.contactUrgence, c.toMap());
  }

  Future<void> modifier(ContactUrgence c) async {
    final db = await AppDatabase.instance.database;
    await db.update(Tables.contactUrgence, c.toMap(),
        where: 'id = ?', whereArgs: [c.id]);
  }

  Future<void> supprimer(String id) async {
    final db = await AppDatabase.instance.database;
    await db.delete(Tables.contactUrgence, where: 'id = ?', whereArgs: [id]);
  }
}
```

### Tester sa logique sans téléphone
Utilisez `ouvrirBaseDeTest()` de `test/helpers/base_memoire.dart` : elle ouvre une
base vide en mémoire avec le vrai schéma (exemple : `test/features/entretien/`). Lancez avec `flutter test`.

### Ajouter un package
`flutter pub add <nom_du_package>` → cela modifie `pubspec.yaml` **et** `pubspec.lock` :
commitez les deux fichiers.

### Clés d'API
Copiez `.env.example` en `.env` et mettez-y les clés reçues **en privé**. Le fichier `.env`
n'est jamais envoyé sur GitHub. Ne collez jamais une clé directement dans le code.

### Se faire aider par Claude
Le fichier **[CLAUDE.md](../CLAUDE.md)** contient tout le contexte du projet (schéma, conventions,
exemples de code). Sur claude.ai : copiez tout son contenu au début d'une nouvelle conversation,
puis présentez-vous (« Je suis Arwa, module Budget… »). Avec Claude Code, il est lu automatiquement.

---

## Étape 6 — Le travail au quotidien

```bash
# 1. Avant de commencer : récupérer le travail des autres
git checkout feature/<votre-module>
git pull origin develop

# 2. Coder, puis enregistrer
git add .
git commit -m "Ajout de l'écran liste des contacts"
git push
```

Quand une partie est terminée (ex. le CRUD) :
1. Sur https://github.com/Oussema166/carnet_voiture → bouton **Compare & pull request**.
2. **base : `develop`** ← compare : `feature/<votre-module>`.
3. Décrivez ce que vous avez fait, demandez une relecture (**Reviewers**) à un membre.
4. Le relecteur vérifie puis clique **Approve**. Ensuite **Merge pull request**.

Faites des Pull Requests **petites et fréquentes** (une par fonctionnalité) : moins de conflits.

---

## Problèmes fréquents

| Problème | Solution |
|---|---|
| `flutter: command not found` | Le dossier `flutter/bin` n'est pas dans le `PATH`. Rouvrez le terminal après l'avoir ajouté. |
| Erreur Gradle / Java au premier build | Vérifiez `flutter doctor -v` : Java doit être en version 17 ou 21. Puis `flutter clean` et relancez. |
| `pubspec.lock` modifié alors que vous n'avez rien ajouté | Mauvaise version de Flutter : revenez à 3.24.4. |
| `push declined` / `protected branch` | Vous êtes sur `develop` ou `main`. Passez sur votre branche : `git checkout feature/<module>`. |
| Conflit lors du `git pull` | Ouvrez les fichiers marqués en conflit dans Android Studio (**Git → Resolve Conflicts**), gardez le bon code, puis `git add .` et `git commit`. En cas de doute, demandez à l'équipe. |
| Erreur SQLite « no such column » après un `git pull` | Le schéma a changé : désinstallez l'app de l'émulateur et relancez. |
