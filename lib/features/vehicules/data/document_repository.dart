import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../logic/enums.dart';
import '../models/document.dart';

class DocumentRepository {
  DocumentRepository({Future<Database> Function()? ouvrirBase})
      : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database);

  final Future<Database> Function() _ouvrirBase;
  static const _uuid = Uuid();

  Future<List<DocumentVehicule>> documents({
    required String vehiculeId,
    DocumentType? type,
  }) async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.document,
      where: type == null
          ? 'vehiculeId = ?'
          : 'vehiculeId = ? AND typeDocument = ?',
      whereArgs: type == null ? [vehiculeId] : [vehiculeId, type.storage],
      orderBy: 'dateAjout DESC',
    );
    return lignes.map(DocumentVehicule.fromMap).toList();
  }

  Future<DocumentVehicule?> document(String id) async {
    final db = await _ouvrirBase();
    final lines = await db.query(
      Tables.document,
      where: 'id = ?',
      whereArgs: [id],
    );
    return lines.isEmpty ? null : DocumentVehicule.fromMap(lines.first);
  }

  Future<DocumentVehicule> creer({
    required String vehiculeId,
    required DocumentType typeDocument,
    required String titre,
    required List<String> cheminsFichiers,
    DateTime? dateExpiration,
    String? echeanceId,
    String? urlCloud,
  }) async {
    final db = await _ouvrirBase();
    final document = DocumentVehicule(
      id: _uuid.v4(),
      vehiculeId: vehiculeId,
      typeDocument: typeDocument,
      titre: titre.trim(),
      cheminsFichiers: cheminsFichiers,
      dateExpiration: dateExpiration,
      echeanceId: echeanceId,
      urlCloud: urlCloud,
      dateAjout: DateTime.now(),
    );
    await db.insert(Tables.document, document.toMap());
    return document;
  }

  Future<DocumentVehicule> modifier(DocumentVehicule document) async {
    final db = await _ouvrirBase();
    final count = await db.update(
      Tables.document,
      document.toMap(),
      where: 'id = ?',
      whereArgs: [document.id],
    );
    if (count == 0) throw StateError('Document introuvable.');
    return document;
  }

  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    await db.delete(Tables.document, where: 'id = ?', whereArgs: [id]);
  }
}
