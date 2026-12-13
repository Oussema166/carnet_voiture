import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../models/parametres.dart';

class ParametresRepository {
  ParametresRepository({Future<Database> Function()? ouvrirBase})
      : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _ouvrirBase;

  Future<ParametresVehicule> charger() async {
    final db = await _ouvrirBase();
    final rows = await db.query(Tables.parametres, where: 'id = 1', limit: 1);
    if (rows.isEmpty) return const ParametresVehicule();
    return ParametresVehicule.fromMap(rows.first);
  }

  Future<ParametresVehicule> enregistrer(ParametresVehicule parametres) async {
    final db = await _ouvrirBase();
    await db.insert(
      Tables.parametres,
      parametres.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return parametres;
  }
}
