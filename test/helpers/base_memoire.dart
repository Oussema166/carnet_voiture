import 'package:carnet_voiture/core/database/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Ouvre une base vide en mémoire, avec exactement le même schéma que l'app
/// (et les données préremplies). À utiliser dans les tests de repository :
///
/// ```dart
/// late Database db;
/// setUp(() async => db = await ouvrirBaseDeTest());
/// tearDown(() => db.close());
/// ```
Future<Database> ouvrirBaseDeTest() {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: AppDatabase.options,
  );
}

/// Insère un véhicule minimal et renvoie son id.
Future<String> insererVehicule(
  Database db, {
  String id = 'v1',
  int kilometrage = 50000,
}) async {
  await db.insert('Vehicule', {
    'id': id,
    'nom': 'Véhicule $id',
    'immatriculation': 'TEST $id',
    'kilometrageActuel': kilometrage,
    'dateCreation': DateTime(2026, 1, 1).toIso8601String(),
  });
  return id;
}
