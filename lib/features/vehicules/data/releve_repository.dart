import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../logic/enums.dart';
import '../models/releve_kilometrique.dart';

class ReleveRepository {
  ReleveRepository({Future<Database> Function()? ouvrirBase})
      : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _ouvrirBase;
  static const _uuid = Uuid();

  Future<List<ReleveKilometrique>> historique(String vehiculeId) async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.releveKilometrique,
      where: 'vehiculeId = ?',
      whereArgs: [vehiculeId],
      orderBy: 'date ASC, rowid ASC',
    );
    return lignes.map(ReleveKilometrique.fromMap).toList();
  }

  Future<ReleveKilometrique?> dernier(String vehiculeId) async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.releveKilometrique,
      where: 'vehiculeId = ?',
      whereArgs: [vehiculeId],
      orderBy: 'date DESC',
      limit: 1,
    );
    return lignes.isEmpty ? null : ReleveKilometrique.fromMap(lignes.first);
  }

  Future<ReleveKilometrique> creer({
    required String vehiculeId,
    required int kilometrage,
    DateTime? date,
    MileageSource source = MileageSource.manuel,
    bool confirmationKmInferieur = false,
  }) async {
    final db = await _ouvrirBase();
    final now = date ?? DateTime.now();
    if (kilometrage < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    final reading = ReleveKilometrique(
      id: _uuid.v4(),
      vehiculeId: vehiculeId,
      date: now,
      kilometrage: kilometrage,
      source: source,
    );
    await db.transaction((txn) async {
      final vehicles = await txn.query(
        Tables.vehicule,
        columns: ['kilometrageActuel'],
        where: 'id = ?',
        whereArgs: [vehiculeId],
        limit: 1,
      );
      if (vehicles.isEmpty) throw StateError('Véhicule introuvable.');
      final current = vehicles.single['kilometrageActuel'] as int;
      final latestRows = await txn.query(
        Tables.releveKilometrique,
        columns: ['date'],
        where: 'vehiculeId = ?',
        whereArgs: [vehiculeId],
        orderBy: 'date DESC, rowid DESC',
        limit: 1,
      );
      final latestDate = latestRows.isEmpty
          ? null
          : DateTime.parse(latestRows.single['date'] as String);
      final affectsCurrent = latestDate == null || !now.isBefore(latestDate);
      if (affectsCurrent && kilometrage < current && !confirmationKmInferieur) {
        throw ArgumentError(
          'Le kilométrage $kilometrage est inférieur au relevé précédent $current.',
        );
      }
      await txn.insert(Tables.releveKilometrique, reading.toMap());
      if (affectsCurrent) {
        await txn.update(
          Tables.vehicule,
          {'kilometrageActuel': kilometrage},
          where: 'id = ?',
          whereArgs: [vehiculeId],
        );
      }
    });
    return reading;
  }

  Future<ReleveKilometrique> ajouter({
    required String vehiculeId,
    required int kilometrage,
    DateTime? date,
    MileageSource source = MileageSource.manuel,
    bool confirmationKmInferieur = false,
  }) =>
      creer(
        vehiculeId: vehiculeId,
        kilometrage: kilometrage,
        date: date,
        source: source,
        confirmationKmInferieur: confirmationKmInferieur,
      );

  Future<ReleveKilometrique> modifier(
    ReleveKilometrique reading, {
    bool confirmationKmInferieur = false,
  }) async {
    if (reading.kilometrage < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    final db = await _ouvrirBase();
    await db.transaction((txn) async {
      final existing = await txn.query(
        Tables.releveKilometrique,
        columns: ['id'],
        where: 'id = ? AND vehiculeId = ?',
        whereArgs: [reading.id, reading.vehiculeId],
        limit: 1,
      );
      if (existing.isEmpty) throw StateError('Relevé introuvable.');
      final vehicle = await txn.query(
        Tables.vehicule,
        columns: ['kilometrageActuel'],
        where: 'id = ?',
        whereArgs: [reading.vehiculeId],
        limit: 1,
      );
      if (vehicle.isEmpty) throw StateError('Véhicule introuvable.');
      final current = vehicle.single['kilometrageActuel'] as int;
      await txn.update(
        Tables.releveKilometrique,
        reading.toMap(),
        where: 'id = ?',
        whereArgs: [reading.id],
      );
      final latest = await txn.query(
        Tables.releveKilometrique,
        columns: ['kilometrage'],
        where: 'vehiculeId = ?',
        whereArgs: [reading.vehiculeId],
        orderBy: 'date DESC, rowid DESC',
        limit: 1,
      );
      final latestKm = latest.single['kilometrage'] as int;
      if (latestKm < current && !confirmationKmInferieur) {
        throw ArgumentError(
          'Le kilométrage $latestKm est inférieur au relevé précédent $current.',
        );
      }
      await txn.update(
        Tables.vehicule,
        {'kilometrageActuel': latestKm},
        where: 'id = ?',
        whereArgs: [reading.vehiculeId],
      );
    });
    return reading;
  }

  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    await db.transaction((txn) async {
      final rows = await txn.query(
        Tables.releveKilometrique,
        columns: ['vehiculeId'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final vehiculeId = rows.single['vehiculeId'] as String;
      await txn.delete(
        Tables.releveKilometrique,
        where: 'id = ?',
        whereArgs: [id],
      );
      final latest = await txn.query(
        Tables.releveKilometrique,
        columns: ['kilometrage'],
        where: 'vehiculeId = ?',
        whereArgs: [vehiculeId],
        orderBy: 'date DESC, rowid DESC',
        limit: 1,
      );
      await txn.update(
        Tables.vehicule,
        {
          'kilometrageActuel':
              latest.isEmpty ? 0 : latest.single['kilometrage'] as int,
        },
        where: 'id = ?',
        whereArgs: [vehiculeId],
      );
    });
  }
}
