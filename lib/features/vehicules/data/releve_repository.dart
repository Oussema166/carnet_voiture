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
      orderBy: 'date ASC',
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
    final vehicle = await db.query(
      Tables.vehicule,
      where: 'id = ?',
      whereArgs: [vehiculeId],
      limit: 1,
    );
    if (vehicle.isEmpty) throw StateError('Véhicule introuvable.');
    final current = vehicle.first['kilometrageActuel'] as int;
    if (kilometrage < current && !confirmationKmInferieur) {
      throw ArgumentError(
        'Le kilométrage $kilometrage est inférieur au relevé précédent $current.',
      );
    }
    final reading = ReleveKilometrique(
      id: _uuid.v4(),
      vehiculeId: vehiculeId,
      date: now,
      kilometrage: kilometrage,
      source: source,
    );
    await db.transaction((txn) async {
      await txn.insert(Tables.releveKilometrique, reading.toMap());
      await txn.update(
        Tables.vehicule,
        {'kilometrageActuel': kilometrage},
        where: 'id = ?',
        whereArgs: [vehiculeId],
      );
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

  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    await db.delete(
      Tables.releveKilometrique,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
