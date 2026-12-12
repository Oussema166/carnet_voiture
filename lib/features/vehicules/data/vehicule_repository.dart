import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../logic/enums.dart';
import '../models/vehicule.dart';

class VehiculeRepository {
  VehiculeRepository({
    Future<Database> Function()? ouvrirBase,
    DateTime Function()? maintenant,
  })  : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database),
        _maintenant = maintenant ?? DateTime.now;

  final Future<Database> Function() _ouvrirBase;
  final DateTime Function() _maintenant;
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
  }) async {
    final normalizedVin = numeroChassis?.trim().toUpperCase();
    if (nom.trim().isEmpty || immatriculation.trim().isEmpty) {
      throw ArgumentError('Le nom et l’immatriculation sont obligatoires.');
    }
    if (kilometrageActuel < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    if (normalizedVin != null &&
        normalizedVin.isNotEmpty &&
        normalizedVin.length != 17) {
      throw ArgumentError('Le numéro de chassis doit contenir 17 caractères.');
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
    await db.transaction((txn) async {
      await txn.insert(Tables.vehicule, vehicle.toMap());
      await txn.insert(Tables.releveKilometrique, {
        'id': _uuid.v4(),
        'vehiculeId': vehicle.id,
        'date': vehicle.dateCreation.toIso8601String(),
        'kilometrage': kilometrageActuel,
        'source': 'manuel',
      });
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
    final normalizedVin = vehicle.numeroChassis?.trim().toUpperCase();
    if (normalizedVin != null &&
        normalizedVin.isNotEmpty &&
        normalizedVin.length != 17) {
      throw ArgumentError('Le numéro de chassis doit contenir 17 caractères.');
    }
    final db = await _ouvrirBase();
    if (vehicle.kilometrageActuel < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    await db.transaction((txn) async {
      final rows = await txn.query(
        Tables.vehicule,
        columns: ['kilometrageActuel'],
        where: 'id = ?',
        whereArgs: [vehicle.id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Véhicule introuvable.');
      final previousKm = rows.single['kilometrageActuel'] as int;
      if (vehicle.kilometrageActuel < previousKm) {
        throw ArgumentError(
          'Le kilométrage ne peut pas diminuer sans confirmation explicite.',
        );
      }
      await txn.update(
        Tables.vehicule,
        vehicle
            .copyWith(
              immatriculation:
                  _normaliserImmatriculation(vehicle.immatriculation),
              numeroChassis: normalizedVin,
            )
            .toMap(),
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
    return vehicle;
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
    await db.transaction((txn) async {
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
      await txn.delete(Tables.vehicule, where: 'id = ?', whereArgs: [id]);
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
  }

  Future<void> delete(String id) => supprimer(id);

  Future<void> setVehiculeActif(String id) async {
    final db = await _ouvrirBase();
    final found = await db.query(
      Tables.vehicule,
      where: 'id = ? AND archive = 0',
      whereArgs: [id],
    );
    if (found.isEmpty) throw StateError('Véhicule introuvable.');
    await db.update(
        Tables.parametres,
        {
          'vehiculeActifId': id,
        },
        where: 'id = 1');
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
