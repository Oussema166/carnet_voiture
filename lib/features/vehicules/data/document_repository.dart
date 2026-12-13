import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../logic/enums.dart';
import '../models/document.dart';
import '../services/image_compressor.dart';

class DocumentRepository {
  DocumentRepository({
    Future<Database> Function()? ouvrirBase,
    ImageCompressor? imageCompressor,
  })  : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database),
        _imageCompressor = imageCompressor ?? ImageCompressor();

  final Future<Database> Function() _ouvrirBase;
  final ImageCompressor _imageCompressor;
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
    Map<String, String> donneesExtraites = const {},
  }) async {
    if (titre.trim().isEmpty) {
      throw ArgumentError('Le titre du document est obligatoire.');
    }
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
      donneesExtraites: donneesExtraites,
    );
    await db.insert(Tables.document, document.toMap());
    return document;
  }

  Future<DocumentVehicule> modifier(DocumentVehicule document) async {
    if (document.titre.trim().isEmpty) {
      throw ArgumentError('Le titre du document est obligatoire.');
    }
    final db = await _ouvrirBase();
    final normalizedDocument = document.copyWithTitle(document.titre.trim());
    late final List<String> removedPaths;
    await db.transaction((txn) async {
      final previous = await txn.query(
        Tables.document,
        where: 'id = ?',
        whereArgs: [document.id],
        limit: 1,
      );
      if (previous.isEmpty) throw StateError('Document introuvable.');
      final existing = DocumentVehicule.fromMap(previous.single);
      await txn.update(
        Tables.document,
        normalizedDocument.toMap(),
        where: 'id = ?',
        whereArgs: [document.id],
      );
      removedPaths = existing.cheminsFichiers
          .where((path) => !normalizedDocument.cheminsFichiers.contains(path))
          .toList();
    });
    for (final path in removedPaths) {
      await _imageCompressor.deleteGenerated(path);
    }
    return normalizedDocument;
  }

  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    final document = await this.document(id);
    if (document == null) return;
    final deleted = await db.transaction((txn) async {
      return txn.delete(Tables.document, where: 'id = ?', whereArgs: [id]);
    });
    if (deleted == 0) return;
    for (final path in document.cheminsFichiers) {
      await _imageCompressor.deleteGenerated(path);
    }
  }
}
