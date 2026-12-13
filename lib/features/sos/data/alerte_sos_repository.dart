
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../models/alerte_sos.dart';

class AlerteSosRepository {
  AlerteSosRepository({
    Future<Database> Function()? ouvrirBase,
  }) : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _ouvrirBase;

  static const _uuid = Uuid();

  Future<String> enregistrerAlerte({
    String? vehiculeId,
    double? latitude,
    double? longitude,
    required String declencheur,
    List<String> contactsPrevenus = const [],
  }) async {
    if (!['manuel', 'choc'].contains(declencheur)) {
      throw ArgumentError('Déclencheur invalide.');
    }

    final db = await _ouvrirBase();
    final id = _uuid.v4();

    final alerte = AlerteSos(
      id: id,
      vehiculeId: vehiculeId,
      dateHeure: DateTime.now(),
      latitude: latitude,
      longitude: longitude,
      declencheur: declencheur,
      contactsPrevenus: contactsPrevenus,
    );

    await db.insert(Tables.alerteSos, alerte.toMap());

    return id;
  }

  // Mettre à jour les contacts pour lesquels Android
  // a accepté la demande d'envoi SMS.
  Future<void> mettreAJourContactsPrevenus({
    required String alerteId,
    required List<String> contactsPrevenus,
  }) async {
    final db = await _ouvrirBase();

    final nombreModifie = await db.update(
      Tables.alerteSos,
      {
        'contactsPrevenus': jsonEncode(contactsPrevenus),
      },
      where: 'id = ?',
      whereArgs: [alerteId],
    );

    if (nombreModifie == 0) {
      throw Exception('Alerte introuvable.');
    }
  }

  Future<List<AlerteSos>> obtenirHistorique() async {
    final db = await _ouvrirBase();

    final resultats = await db.query(
      Tables.alerteSos,
      orderBy: 'dateHeure DESC',
    );

    return resultats.map(AlerteSos.fromMap).toList();
  }

  Future<AlerteSos?> obtenirAlerte(String id) async {
    final db = await _ouvrirBase();

    final resultats = await db.query(
      Tables.alerteSos,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (resultats.isEmpty) return null;

    return AlerteSos.fromMap(resultats.first);
  }

  Future<void> annulerAlerte(String id) async {
    final db = await _ouvrirBase();

    final nombreModifie = await db.update(
      Tables.alerteSos,
      {'statut': 'annulee'},
      where: 'id = ?',
      whereArgs: [id],
    );

    if (nombreModifie == 0) {
      throw Exception('Alerte introuvable.');
    }
  }
}
