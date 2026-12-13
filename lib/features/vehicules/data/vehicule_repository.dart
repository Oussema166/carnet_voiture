import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../logic/enums.dart';
import '../models/document.dart';
import '../models/vehicule.dart';
import '../services/image_compressor.dart';
import '../services/vin_service.dart';

class VehiculeRepository {
  VehiculeRepository({
    Future<Database> Function()? ouvrirBase,
    DateTime Function()? maintenant,
    ImageCompressor? imageCompressor,
  })  : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database),
        _maintenant = maintenant ?? DateTime.now,
        _imageCompressor = imageCompressor ?? ImageCompressor();

  final Future<Database> Function() _ouvrirBase;
  final DateTime Function() _maintenant;
  final ImageCompressor _imageCompressor;
  static const _uuid = Uuid();

  Future<List<Vehicule>> vehicules({bool inclureArchives = false}) async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.vehicule,
      where: inclureArchives ? null : 'archive = 0',
      orderBy: 'nom ASC',
    );
    return lignes.map(Vehicule.fromMap).toList();
  }

  Future<List<Vehicule>> lister({bool inclureArchives = false}) =>
      vehicules(inclureArchives: inclureArchives);

  Future<Vehicule?> vehicule(String id) async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.vehicule,
      where: 'id = ?',
      whereArgs: [id],
    );
    return lignes.isEmpty ? null : Vehicule.fromMap(lignes.first);
  }

  Future<Vehicule?> getVehicule(String id) => vehicule(id);

  Future<Vehicule> creer({
    required String nom,
    required String immatriculation,
    String? marque,
    String? modele,
    String? numeroChassis,
    int? annee,
    FuelType? carburant,
    int? puissanceFiscale,
    int kilometrageActuel = 0,
    String? photoChemin,
    DocumentDraft? document,
  }) async {
    final normalizedVin = _texteOptionnel(numeroChassis)?.toUpperCase();
    if (nom.trim().isEmpty || immatriculation.trim().isEmpty) {
      throw ArgumentError('Le nom et l’immatriculation sont obligatoires.');
    }
    if (kilometrageActuel < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    if (normalizedVin != null && !VinService.validVin(normalizedVin)) {
      throw ArgumentError('Le numéro de châssis doit être un VIN valide.');
    }
    final db = await _ouvrirBase();
    final vehicle = Vehicule(
      id: _uuid.v4(),
      nom: nom.trim(),
      marque: _texteOptionnel(marque),
      modele: _texteOptionnel(modele),
      immatriculation: _normaliserImmatriculation(immatriculation),
      numeroChassis: normalizedVin,
      annee: annee,
      carburant: carburant,
      puissanceFiscale: puissanceFiscale,
      kilometrageActuel: kilometrageActuel,
      photoChemin: photoChemin,
      archive: false,
      dateCreation: _maintenant(),
    );
    if (document != null && document.titre.trim().isEmpty) {
      throw ArgumentError('Le titre du document est obligatoire.');
    }
    await db.transaction((txn) async {
      await txn.insert(Tables.vehicule, vehicle.toMap());
      await txn.insert(Tables.releveKilometrique, {
        'id': _uuid.v4(),
        'vehiculeId': vehicle.id,
        'date': vehicle.dateCreation.toIso8601String(),
        'kilometrage': kilometrageActuel,
        'source': 'manuel',
      });
      if (document != null) {
        await txn.insert(
          Tables.document,
          DocumentVehicule(
            id: _uuid.v4(),
            vehiculeId: vehicle.id,
            typeDocument: document.typeDocument,
            titre: document.titre.trim(),
            cheminsFichiers: document.cheminsFichiers,
            dateExpiration: document.dateExpiration,
            dateAjout: _maintenant(),
            donneesExtraites: document.donneesExtraites,
          ).toMap(),
        );
      }
      final settings = await txn.query(
        Tables.parametres,
        where: 'id = 1',
        columns: ['vehiculeActifId'],
      );
      if (settings.isEmpty || settings.first['vehiculeActifId'] == null) {
        await txn.update(
            Tables.parametres,
            {
              'vehiculeActifId': vehicle.id,
            },
            where: 'id = 1');
      }
    });
    return vehicle;
  }

  Future<Vehicule> ajouter({
    required String nom,
    required String immatriculation,
    String? marque,
    String? modele,
    String? numeroChassis,
    int? annee,
    FuelType? carburant,
    int? puissanceFiscale,
    int kilometrageActuel = 0,
    String? photoChemin,
  }) =>
      creer(
        nom: nom,
        immatriculation: immatriculation,
        marque: marque,
        modele: modele,
        numeroChassis: numeroChassis,
        annee: annee,
        carburant: carburant,
        puissanceFiscale: puissanceFiscale,
        kilometrageActuel: kilometrageActuel,
        photoChemin: photoChemin,
      );

  Future<Vehicule> modifier(Vehicule vehicle) async {
    final normalizedVin = _texteOptionnel(vehicle.numeroChassis)?.toUpperCase();
    if (vehicle.nom.trim().isEmpty || vehicle.immatriculation.trim().isEmpty) {
      throw ArgumentError('Le nom et l’immatriculation sont obligatoires.');
    }
    if (normalizedVin != null && !VinService.validVin(normalizedVin)) {
      throw ArgumentError('Le numéro de châssis doit être un VIN valide.');
    }
    final db = await _ouvrirBase();
    if (vehicle.kilometrageActuel < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    final normalizedVehicle = Vehicule(
      id: vehicle.id,
      nom: vehicle.nom.trim(),
      marque: _texteOptionnel(vehicle.marque),
      modele: _texteOptionnel(vehicle.modele),
      immatriculation: _normaliserImmatriculation(vehicle.immatriculation),
      numeroChassis: normalizedVin,
      annee: vehicle.annee,
      carburant: vehicle.carburant,
      puissanceFiscale: vehicle.puissanceFiscale,
      kilometrageActuel: vehicle.kilometrageActuel,
      photoChemin: _texteOptionnel(vehicle.photoChemin),
      archive: vehicle.archive,
      dateCreation: vehicle.dateCreation,
    );
    String? previousPhoto;
    await db.transaction((txn) async {
      final rows = await txn.query(
        Tables.vehicule,
        columns: ['kilometrageActuel', 'photoChemin'],
        where: 'id = ?',
        whereArgs: [vehicle.id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Véhicule introuvable.');
      final previousKm = rows.single['kilometrageActuel'] as int;
      previousPhoto = rows.single['photoChemin'] as String?;
      if (vehicle.kilometrageActuel < previousKm) {
        throw ArgumentError(
          'Le kilométrage ne peut pas diminuer sans confirmation explicite.',
        );
      }
      await txn.update(
        Tables.vehicule,
        normalizedVehicle.toMap(),
        where: 'id = ?',
        whereArgs: [vehicle.id],
      );
      if (vehicle.kilometrageActuel > previousKm) {
        await txn.insert(Tables.releveKilometrique, {
          'id': _uuid.v4(),
          'vehiculeId': vehicle.id,
          'date': _maintenant().toIso8601String(),
          'kilometrage': vehicle.kilometrageActuel,
          'source': 'manuel',
        });
      }
    });
    if (previousPhoto != normalizedVehicle.photoChemin &&
        previousPhoto != null) {
      await _imageCompressor.deleteGenerated(previousPhoto!);
    }
    return normalizedVehicle;
  }

  Future<void> archiver(String id, {bool archive = true}) async {
    final db = await _ouvrirBase();
    await db.transaction((txn) async {
      final count = await txn.update(
        Tables.vehicule,
        {'archive': archive ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) throw StateError('Véhicule introuvable.');
      if (archive) {
        final settings = await txn.query(
          Tables.parametres,
          where: 'id = 1',
          columns: ['vehiculeActifId'],
        );
        if (settings.isNotEmpty && settings.single['vehiculeActifId'] == id) {
          final next = await txn.query(
            Tables.vehicule,
            columns: ['id'],
            where: 'archive = 0',
            orderBy: 'nom COLLATE NOCASE ASC',
            limit: 1,
          );
          await txn.update(
            Tables.parametres,
            {'vehiculeActifId': next.isEmpty ? null : next.single['id']},
            where: 'id = 1',
          );
        }
      }
    });
  }

  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    final documentFiles = <String>[];
    await db.transaction((txn) async {
      final vehicles = await txn.query(
        Tables.vehicule,
        columns: ['photoChemin'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final vehiclePhoto =
          vehicles.isEmpty ? null : vehicles.single['photoChemin'] as String?;
      if (vehiclePhoto != null) documentFiles.add(vehiclePhoto);
      final documents = await txn.query(
        Tables.document,
        columns: ['cheminsFichiers'],
        where: 'vehiculeId = ?',
        whereArgs: [id],
      );
      for (final document in documents) {
        final encoded = document['cheminsFichiers'] as String?;
        if (encoded == null || encoded.isEmpty) continue;
        final paths = jsonDecode(encoded);
        if (paths is List) documentFiles.addAll(paths.whereType<String>());
      }
      final active = await txn.query(
        Tables.parametres,
        where: 'id = 1',
        columns: ['vehiculeActifId'],
      );
      if (active.isNotEmpty && active.first['vehiculeActifId'] == id) {
        await txn.update(
            Tables.parametres,
            {
              'vehiculeActifId': null,
            },
            where: 'id = 1');
      }
      final deleted = await txn.delete(
        Tables.vehicule,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (deleted == 0) throw StateError('Véhicule introuvable.');
      if (active.isNotEmpty && active.single['vehiculeActifId'] == id) {
        final next = await txn.query(
          Tables.vehicule,
          columns: ['id'],
          where: 'archive = 0',
          orderBy: 'nom COLLATE NOCASE ASC',
          limit: 1,
        );
        await txn.update(
          Tables.parametres,
          {'vehiculeActifId': next.isEmpty ? null : next.single['id']},
          where: 'id = 1',
        );
      }
    });
    for (final path in documentFiles) {
      await _imageCompressor.deleteGenerated(path);
    }
  }

  Future<void> delete(String id) => supprimer(id);

  Future<void> setVehiculeActif(String id) async {
    final db = await _ouvrirBase();
    await db.transaction((txn) async {
      final found = await txn.query(
        Tables.vehicule,
        columns: ['id'],
        where: 'id = ? AND archive = 0',
        whereArgs: [id],
      );
      if (found.isEmpty) throw StateError('Véhicule introuvable.');
      final updated = await txn.update(
        Tables.parametres,
        {'vehiculeActifId': id},
        where: 'id = 1',
      );
      if (updated == 0) throw StateError('Paramètres introuvables.');
    });
  }

  Future<Vehicule?> vehiculeActif() async {
    final db = await _ouvrirBase();
    final settings = await db.query(
      Tables.parametres,
      where: 'id = 1',
      columns: ['vehiculeActifId'],
    );
    if (settings.isEmpty || settings.first['vehiculeActifId'] == null) {
      return null;
    }
    return vehicule(settings.first['vehiculeActifId'] as String);
  }

  Future<String?> activeVehicleId() async {
    final v = await vehiculeActif();
    return v?.id;
  }

  static String _normaliserImmatriculation(String value) =>
      value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');

  static String? _texteOptionnel(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
