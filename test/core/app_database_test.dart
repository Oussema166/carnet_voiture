import 'package:carnet_voiture/core/database/app_database.dart';
import 'package:carnet_voiture/core/database/tables.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Ouvre une base vide en mémoire, avec exactement le même schéma que l'app.
/// À réutiliser dans vos propres tests de repository.
Future<Database> ouvrirBaseDeTest() {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: AppDatabase.options,
  );
}

int? firstIntValue(List<Map<String, Object?>> l) =>
    l.isEmpty ? null : l.first.values.first as int?;

void main() {
  late Database db;

  setUp(() async => db = await ouvrirBaseDeTest());
  tearDown(() async => db.close());

  test('les 16 tables sont créées', () async {
    final lignes = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata'",
    );
    final noms = lignes.map((l) => l['name']).toSet();
    expect(noms, Tables.toutes.toSet());
  });

  test('les données initiales sont présentes', () async {
    expect(firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM ${Tables.typeEcheance}')), 9);
    expect(firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM ${Tables.contactUrgence}')), 4);
    final p = await db.query(Tables.parametres);
    expect(p.single['langue'], 'fr');
  });

  test('supprimer un véhicule supprime ses données (cascade)', () async {
    await db.insert(Tables.vehicule, {
      'id': 'v1',
      'nom': 'Clio',
      'immatriculation': '123 TU 4567',
      'dateCreation': DateTime.now().toIso8601String(),
    });
    await db.insert(Tables.echeance, {
      'id': 'e1',
      'vehiculeId': 'v1',
      'typeEcheanceId': 'type_vidange',
    });
    await db.insert(Tables.depense, {
      'id': 'd1',
      'vehiculeId': 'v1',
      'categorie': 'carburant',
      'montant': 60.5,
      'date': '2026-12-11',
    });

    await db.delete(Tables.vehicule, where: 'id = ?', whereArgs: ['v1']);

    expect(await db.query(Tables.echeance), isEmpty);
    expect(await db.query(Tables.depense), isEmpty);
  });

  test('une clé étrangère invalide est refusée', () async {
    expect(
      () => db.insert(Tables.echeance, {
        'id': 'e2',
        'vehiculeId': 'inexistant',
        'typeEcheanceId': 'type_vidange',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
}
