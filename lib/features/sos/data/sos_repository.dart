
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../models/contact_urgence.dart';

class SosRepository {
  SosRepository({
    Future<Database> Function()? ouvrirBase,
  }) : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _ouvrirBase;

  static const _uuid = Uuid();

  // Récupérer tous les contacts, avec les prioritaires en premier.
  Future<List<ContactUrgence>> obtenirContacts() async {
    final db = await _ouvrirBase();

    final resultats = await db.query(
      Tables.contactUrgence,
      orderBy: 'prioritaire DESC, ordre ASC, nom ASC',
    );

    return resultats.map(ContactUrgence.fromMap).toList();
  }

  // Ajouter un contact.
  Future<String> ajouterContact({
    required String nom,
    required String telephone,
    required String type,
    bool prioritaire = false,
    String? note,
  }) async {
    final db = await _ouvrirBase();
    final id = _uuid.v4();

    await db.insert(Tables.contactUrgence, {
      'id': id,
      'nom': nom.trim(),
      'telephone': telephone.trim(),
      'type': type,
      'prioritaire': prioritaire ? 1 : 0,
      'ordre': 0,
      'note': note?.trim(),
    });

    return id;
  }

  // Modifier un contact.
  Future<void> modifierContact(ContactUrgence contact) async {
    final db = await _ouvrirBase();

    final nombreModifie = await db.update(
      Tables.contactUrgence,
      contact.toMap(),
      where: 'id = ?',
      whereArgs: [contact.id],
    );

    if (nombreModifie == 0) {
      throw Exception('Contact introuvable.');
    }
  }

  // Supprimer un contact personnel.
  // Les numéros officiels ne peuvent pas être supprimés.
  Future<void> supprimerContact(String id) async {
    final db = await _ouvrirBase();

    final contacts = await db.query(
      Tables.contactUrgence,
      columns: ['type'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (contacts.isEmpty) {
      throw Exception('Contact introuvable.');
    }

    if (contacts.first['type'] == 'officiel') {
      throw Exception('Les contacts officiels ne peuvent pas être supprimés.');
    }

    await db.delete(
      Tables.contactUrgence,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
