# Module Véhicules — Maram

## Architecture

- `models/` : entités SQLite Vehicule, ReleveKilometrique, Document et Parametres.
- `data/` : repositories injectables avec une base SQLite pour les tests.
- `logic/` : enums, rythme kilométrique, estimation de seuils et provider actif.
- `services/` : NHTSA vPIC, ML Kit OCR et compression d'images.
- `contracts/` : `VehicleProfileDto` et `VehicleProviderContract` pour Ahmed, Oussema, Adem, Sinda et Arwa.
- `screens/` : véhicules, relevés, documents et paramètres.

## Flux hors ligne

Les données sont enregistrées uniquement dans SQLite. Les photos sont compressées en JPEG 80 avec un côté maximum de 1600 px et stockées dans les documents privés de l'application.

Le décodage VIN appelle NHTSA uniquement lors de la saisie. Toute erreur réseau ou absence de résultat laisse tous les champs modifiables et affiche un bandeau non bloquant.

ML Kit traite les photos sur l'appareil. Les candidats du compteur sont filtrés puis proposés à l'utilisateur. Les dates OCR DD/MM/YYYY, YYYY-MM-DD et DD-MM-YYYY sont proposées pour validation.

Depuis la carte du véhicule actif, les actions **Compteur** et **Papiers** sont
directement accessibles. Le scan document ouvre la caméra, permet de capturer
plusieurs pages et exécute l'OCR sur chacune. L'import galerie accepte plusieurs
images. Dans le visualiseur, le remplacement cible uniquement la page affichée.
La galerie Documents de l'accueil ouvre les papiers du véhicule actif. Les
pages produites par un scan annulé sont supprimées. Le visualiseur permet de
modifier le titre, le type et l'expiration, et supprime les fichiers locaux
quand le document est supprimé.

Un kilométrage saisi lors de la création crée le relevé initial. Une hausse du
kilométrage lors d'une modification crée également un relevé historisé; l'édition
du véhicule ne permet pas de contourner le parcours de validation d'un relevé à
la baisse. Les relevés peuvent être corrigés ou supprimés; le kilométrage
courant est recalculé après suppression. Une intervention d'entretien historise
également son kilométrage avec la source `intervention`, dans la même
transaction que sa clôture. Archiver le véhicule actif bascule vers un véhicule
non archivé.

Le détail du véhicule expose le calcul du rythme et estime automatiquement la
date des échéances kilométriques déjà enregistrées par Entretien, en plus d'un
seuil saisi manuellement. Le contrat `VehicleProfileDto` propose aussi
`estimateMileageDeadline` afin qu'Oussema utilise la même logique sans accéder
directement à SQLite.

## Contrats partagés

`VehicleProfileDto` expose l'identifiant, l'immatriculation, le nom, le kilométrage courant et le rythme sur 90 jours. `VehicleProviderContract` expose le véhicule actif sous forme de stream et via les méthodes asynchrones.

## Tester

```bash
flutter pub get
flutter analyze
flutter test test/features/vehicules
flutter test
```

### Checklist appareil/émulateur

Voir [les scénarios de test manuel](../../../docs/scenarios-test-maram.md) pour
les préconditions, actions détaillées et résultats attendus.

Checklist rapide :

1. Ajouter un véhicule avec VIN, immatriculation, photo et kilométrage.
2. Vérifier la saisie manuelle et OCR du compteur, les candidats et le garde
   kilométrique inférieur.
3. Vérifier le rythme et la date estimée d'un seuil.
4. Scanner plusieurs pages d'un document, importer plusieurs photos, remplacer
   une page, renommer et supprimer.
5. Redémarrer hors ligne et vérifier la persistance des véhicules, relevés,
   documents et paramètres.
6. Passer en arabe/RTL puis revenir en français; vérifier aussi le thème.
