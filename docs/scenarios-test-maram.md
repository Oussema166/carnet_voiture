# Scénarios de test manuel — Module Véhicules (Maram)

Ce guide vérifie les parcours visibles dans l'application, l'OCR sur appareil,
les appels réseau facultatifs et la persistance SQLite. Les données de test
sont fictives.

## Préparation

1. Utiliser un téléphone/émulateur Android avec caméra disponible et connexion
   Internet. Pour les tests hors ligne, désactiver Wi-Fi et données mobiles.
2. Autoriser la caméra à la première demande. Tester ensuite aussi le refus de
   permission dans les scénarios dédiés.
3. Depuis l'accueil, ouvrir **Véhicules**. Ajouter un véhicule de test avant
   d'ouvrir **Compteur** ou **Papiers**.
4. Pour vérifier le redémarrage, fermer complètement l'application puis la
   relancer. Ne pas effacer les données entre les étapes de persistance.

## A. Véhicules, VIN et véhicule actif

### MAR-VEH-01 — Premier véhicule et relevé initial

**Étapes**

1. Ajouter un véhicule avec le nom `Voiture test`, immatriculation
   `123 tu 4567` et kilométrage `52 000`.
2. Renseigner marque/modèle manuellement et enregistrer.
3. Revenir à la liste des véhicules.

**Résultat attendu**

- Le véhicule apparaît avec une immatriculation normalisée en majuscules.
- Il est défini comme véhicule actif si aucun véhicule actif n'existait.
- La carte active expose les actions **Compteur** et **Papiers**.
- Un relevé initial de 52 000 km est présent dans l'historique.

### MAR-VEH-02 — VIN décodé en ligne

**Étapes**

1. Ajouter un nouveau véhicule et saisir un VIN valide de 17 caractères.
2. Appuyer sur l'icône de décodage (ou valider le champ).
3. Attendre la fin de l'indicateur de chargement.

**Résultat attendu**

- La marque, le modèle, l'année et le carburant disponibles dans la réponse
  NHTSA sont préremplis.
- Le message de résultat est visible; les valeurs restent modifiables.
- L'enregistrement ne requiert pas de champ que NHTSA ne fournit pas.

### MAR-VEH-03 — VIN invalide, réponse partielle ou hors ligne

**Étapes**

1. Essayer un VIN trop court, puis un VIN de 17 caractères contenant I, O ou
   Q, puis un VIN valide avec le réseau désactivé.
2. Saisir les champs à la main et enregistrer.

**Résultat attendu**

- Le VIN incomplet ou contenant I, O ou Q affiche une indication claire et
  empêche seulement l'enregistrement d'un numéro de châssis mal formé.
- L'indisponibilité de NHTSA affiche un message de saisie manuelle.
- L'application ne se bloque pas et les données saisies sont enregistrées.

### MAR-VEH-04 — Unicité, modification et archivage

**Étapes**

1. Créer un deuxième véhicule avec la même immatriculation que MAR-VEH-01.
2. Modifier le nom du premier véhicule et enregistrer.
3. Archiver le véhicule actif, puis consulter le filtre **Archivé**.
4. Désarchiver le véhicule.

**Résultat attendu**

- Le doublon est refusé avec un message lisible, sans fermer l'écran.
- Les modifications sont conservées après fermeture et réouverture.
- Un véhicule archivé n'est pas proposé comme actif; un autre véhicule non
  archivé devient actif si disponible.
- Le filtre permet de retrouver et restaurer le véhicule archivé.

### MAR-VEH-05 — Changement et suppression du véhicule actif

**Étapes**

1. Créer deux véhicules, puis définir le second comme actif depuis la liste.
2. Supprimer le second et confirmer le dialogue de suppression.
3. Annuler une suppression dans un second essai.

**Résultat attendu**

- Le badge et la carte active reflètent immédiatement le changement.
- La confirmation avertit de la suppression des relevés, documents et autres
  données liées.
- Confirmer supprime en cascade les données du véhicule; un autre véhicule
  non archivé devient actif.
- Annuler ne modifie aucune donnée.

## B. Compteur, OCR et estimations kilométriques

### MAR-KM-01 — Saisie manuelle et historique

**Étapes**

1. Depuis la carte active, appuyer sur **Compteur**.
2. Saisir `52 350` et enregistrer.
3. Quitter puis rouvrir l'écran Compteur.

**Résultat attendu**

- Le relevé date/valeur/source `manuel` apparaît dans l'historique.
- Le kilométrage courant du véhicule devient 52 350.
- La valeur est toujours présente après redémarrage de l'application.

### MAR-KM-02 — Photo du compteur et OCR ML Kit

**Étapes**

1. Appuyer sur **Scanner le compteur** et cadrer nettement l'odomètre.
2. Prendre une photo, puis consulter la prévisualisation et les candidats.
3. Choisir un candidat, le corriger si nécessaire, puis enregistrer.

**Résultat attendu**

- La reconnaissance est exécutée sur l'appareil; aucune connexion n'est
  nécessaire.
- La photo et les candidats sont affichés, le champ reste éditable.
- Le relevé est sauvegardé avec la source `photo`.
- Si aucun candidat fiable n'est détecté, le message propose la saisie manuelle.

### MAR-KM-03 — Bruit OCR et compteur inférieur

**Étapes**

1. Scanner une photo où le compteur de trajet ou la température est visible.
2. Vérifier que les chiffres du trajet/température ne sont pas proposés comme
   valeur principale lorsqu'ils apparaissent sur leurs lignes OCR dédiées.
3. Saisir une valeur inférieure au kilométrage actuel et essayer d'enregistrer.
4. Annuler, puis répéter en confirmant explicitement.

**Résultat attendu**

- Les candidats restent modifiables et la photo est conservée pendant la saisie.
- La valeur inférieure n'est jamais enregistrée sans confirmation.
- Annuler conserve le kilométrage courant; confirmer enregistre le relevé
  corrigé et met à jour la valeur courante.

### MAR-KM-04 — Rythme sur 90 jours et date cible

**Étapes**

1. Enregistrer deux relevés en choisissant leur date, séparés de 30 jours et
   de 900 km.
2. Ouvrir le détail du véhicule et consulter le rythme moyen.
3. Enregistrer depuis Entretien une échéance avec un seuil kilométrique futur.
4. Ouvrir le détail du véhicule et vérifier l’estimation de cette échéance.
5. Saisir aussi une cible manuelle de 1 000 km au-dessus du kilométrage courant.
6. Répéter avec moins de deux relevés datés.

**Résultat attendu**

- Le rythme affiché est environ `30 km/j`.
- La date estimée utilise le rythme et la distance restante (environ 34 jours
  pour 1 000 km à 30 km/j, arrondie au jour supérieur).
- Sans historique suffisant, aucune date trompeuse n'est affichée et l'aide
  explique qu'il faut deux relevés.

### MAR-KM-05 — Relevé provenant d'une intervention

**Étapes**

1. Dans Entretien, créer une échéance kilométrique pour le véhicule actif.
2. Clôturer l'échéance avec un kilométrage supérieur au kilométrage courant.
3. Vérifier l'historique Compteur et le détail du véhicule.
4. Répéter avec un kilométrage d'intervention inférieur au courant.

**Résultat attendu**

- La clôture crée, dans la même transaction, une intervention et un relevé
  portant la source `intervention`.
- Un kilométrage d'intervention supérieur met à jour le courant; une valeur
  inférieure est conservée dans l'historique sans faire baisser le courant.
- Le seuil kilométrique de l'échéance s'affiche avec une date estimée si le
  rythme est calculable.

### MAR-KM-06 — Correction et suppression d'un relevé

**Étapes**

1. Depuis l'historique, modifier le kilométrage et la date d'un relevé ancien.
2. Vérifier que la valeur courante ne change pas si le relevé reste historique.
3. Modifier à la baisse le relevé le plus récent, puis annuler la confirmation.
4. Recommencer en confirmant, puis supprimer ce relevé.

**Résultat attendu**

- Les corrections et suppressions sont persistées dans SQLite.
- Une baisse du relevé courant nécessite une confirmation explicite.
- Après suppression, le kilométrage courant est recalculé à partir du dernier
  relevé restant.

## C. Documents, pages multiples et OCR

### MAR-DOC-01 — Scan caméra multipage

**Étapes**

1. Depuis **Papiers**, appuyer sur **Scanner un document**.
2. Capturer le recto d'une carte grise.
3. Choisir **Ajouter une page**, capturer le verso, puis **Terminer le scan**.
4. Choisir le type, vérifier le titre et la date OCR, puis enregistrer.

**Résultat attendu**

- Le bouton ouvre directement la caméra, et non la galerie.
- Les deux pages sont compressées, enregistrées en stockage privé et liées au
  même document.
- L'OCR est lancé sur chaque page; le titre et la date détectés sont
  préremplis mais modifiables.
- Le document apparaît dans la galerie après enregistrement.

### MAR-DOC-02 — Import galerie et filtrage

**Étapes**

1. Utiliser l'action galerie pour sélectionner plusieurs images.
2. Enregistrer des documents de types différents.
3. Filtrer successivement par assurance, carte grise et tous les documents.

**Résultat attendu**

- Chaque image importée est compressée à 1 600 px maximum sur le côté long et
  encodée en JPEG qualité 80.
- Chaque document conserve ses pages et son type.
- Le filtre n'affiche que le type sélectionné.

### MAR-DOC-03 — OCR des dates et statut d'expiration

**Étapes**

1. Scanner/importer des pages contenant des dates aux formats
   `31/12/2027`, `2028-03-15` et `31-12-2028`.
2. Examiner et modifier la date préremplie avant sauvegarde.
3. Tester un document expiré, un document expirant dans les 30 jours et un
   document valide au-delà.

**Résultat attendu**

- Les formats indiqués sont reconnus, les dates calendaires impossibles sont
  ignorées.
- L'utilisateur garde le dernier mot sur la date avant sauvegarde.
- Les statuts **Expiré**, **Expire bientôt** et **À jour** sont cohérents.
- Si OCR échoue, le document peut quand même être enregistré manuellement.

### MAR-DOC-04 — Consultation, remplacement, renommage et suppression

**Étapes**

1. Ouvrir un document multipage et passer à la deuxième page.
2. Zoomer/déplacer l'image, puis remplacer uniquement la page courante par une
   photo prise ou choisie dans la galerie.
3. Modifier le titre, le type et la date d'expiration; fermer/réouvrir.
4. Supprimer avec confirmation.

**Résultat attendu**

- Le visualiseur est plein écran, sombre, zoomable et affiche le compteur de
  pages.
- Remplacer une page ne modifie pas les autres pages.
- Le titre, le type et la date d'expiration persistent.
- Supprimer enlève l'entrée et ses pages locales du document.

### MAR-DOC-05 — Annulation avant enregistrement

**Étapes**

1. Scanner une ou plusieurs pages, puis fermer le formulaire sans enregistrer.
2. Rouvrir la galerie et vérifier qu'aucun document n'a été ajouté.

**Résultat attendu**

- Les pages temporaires produites par le scan annulé sont supprimées du
  stockage privé de l'application.

## D. Réglages, hors ligne et persistance

### MAR-APP-01 — Langue, RTL et thème

**Étapes**

1. Dans Paramètres, choisir l'arabe, enregistrer et parcourir Véhicules,
   Compteur et Papiers.
2. Choisir le thème sombre, enregistrer.
3. Fermer puis relancer l'application.
4. Revenir en français et au thème système.

**Résultat attendu**

- La langue, le sens RTL/LTR et le thème changent immédiatement après
  enregistrement et sont conservés au redémarrage.
- Les actions principales du module restent accessibles dans les deux sens.

### MAR-APP-02 — Données persistantes et fonctionnement hors ligne

**Étapes**

1. Créer un véhicule, un relevé et un document.
2. Désactiver le réseau, redémarrer l'application et consulter les trois objets.
3. Essayer le décodage VIN hors ligne, puis l'OCR d'une photo locale.

**Résultat attendu**

- Véhicules, relevés, documents et paramètres SQLite restent disponibles hors
  ligne et après redémarrage.
- Le décodage VIN affiche le mode manuel sans empêcher l'enregistrement.
- L'OCR continue localement sur l'appareil.

### MAR-APP-03 — Refus de la caméra

**Étapes**

1. Révoquer/refuser la permission caméra depuis les paramètres système.
2. Relancer le scan compteur puis le scan document.
3. Utiliser **Ouvrir les réglages**, accorder la permission et réessayer.

**Résultat attendu**

- Un message de permission apparaît avec un accès aux réglages.
- Le reste du module (saisie manuelle/import galerie) demeure utilisable.

## Tests automatisés

À la racine du projet :

```bash
flutter pub get
flutter analyze
flutter test test/features/vehicules
flutter test
```

Les tests automatisés couvrent le calcul du rythme et des échéances, le
filtrage de valeurs OCR bruitées, la validation VIN, la conversion NHTSA hors
ligne, le CRUD SQLite, l'historique lors d'une modification et la bascule du
véhicule actif après archivage.
