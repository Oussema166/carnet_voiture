import 'dart:math';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../logic/dates.dart';
import '../logic/echeance_logic.dart';
import '../models/echeance.dart';
import '../models/intervention.dart';
import '../models/type_echeance.dart';

/// Accès aux tables TypeEcheance, Echeance et Intervention.
class EntretienRepository {
  EntretienRepository({
    Future<Database> Function()? ouvrirBase,
    DateTime Function()? maintenant,
  })  : _ouvrirBase = ouvrirBase ?? (() => AppDatabase.instance.database),
        _maintenant = maintenant ?? DateTime.now;

  final Future<Database> Function() _ouvrirBase;

  /// Horloge injectable pour les tests.
  final DateTime Function() _maintenant;

  static const _uuid = Uuid();

  // ---------------------------------------------------------------------------
  // Catalogue et véhicules
  // ---------------------------------------------------------------------------

  Future<List<TypeEcheance>> typesEcheance() async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.typeEcheance,
      orderBy: "code = 'AUTRE', categorie, libelle",
    );
    return lignes.map(TypeEcheance.fromMap).toList();
  }

  /// Véhicules non archivés.
  /// TODO(intégration) : utiliser le VehiculeRepository de Maram.
  Future<List<VehiculeResume>> vehicules() async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.vehicule,
      columns: ['id', 'nom', 'immatriculation', 'kilometrageActuel'],
      where: 'archive = 0',
      orderBy: 'nom',
    );
    return lignes.map(VehiculeResume.fromMap).toList();
  }

  Future<Map<String, int>> _kmParVehicule(DatabaseExecutor db) async {
    final lignes = await db.query(
      Tables.vehicule,
      columns: ['id', 'kilometrageActuel'],
    );
    return {
      for (final l in lignes) l['id'] as String: l['kilometrageActuel'] as int,
    };
  }

  Future<int?> _kmVehicule(DatabaseExecutor db, String vehiculeId) async {
    final l = await db.query(
      Tables.vehicule,
      columns: ['kilometrageActuel'],
      where: 'id = ?',
      whereArgs: [vehiculeId],
    );
    return l.isEmpty ? null : l.first['kilometrageActuel'] as int;
  }

  // ---------------------------------------------------------------------------
  // Échéances — CRUD
  // ---------------------------------------------------------------------------

  /// Liste des échéances, filtrées par véhicule et/ou statut.
  /// Les statuts sont recalculés (date du jour, km actuel) et mis à jour en base.
  /// Tri : en retard, bientôt, à jour, faites ; puis par date.
  Future<List<Echeance>> echeances({
    String? vehiculeId,
    StatutEcheance? statut,
  }) async {
    final db = await _ouvrirBase();
    final lignes = await db.query(
      Tables.echeance,
      where: vehiculeId == null ? null : 'vehiculeId = ?',
      whereArgs: vehiculeId == null ? null : [vehiculeId],
    );
    final km = await _kmParVehicule(db);
    final aujourdhui = _maintenant();

    final batch = db.batch();
    var aMettreAJour = 0;
    final resultat = <Echeance>[];
    for (final ligne in lignes) {
      var e = Echeance.fromMap(ligne);
      final s = statutActuel(
        e,
        kmActuel: km[e.vehiculeId],
        aujourdhui: aujourdhui,
      );
      if (s != e.statut) {
        e = e.avecStatut(s);
        batch.update(
          Tables.echeance,
          {'statut': s.code},
          where: 'id = ?',
          whereArgs: [e.id],
        );
        aMettreAJour++;
      }
      if (statut == null || e.statut == statut) resultat.add(e);
    }
    if (aMettreAJour > 0) await batch.commit(noResult: true);

    resultat.sort(_comparer);
    return resultat;
  }

  static int _comparer(Echeance a, Echeance b) {
    final s = a.statut.index.compareTo(b.statut.index);
    if (s != 0) return s;
    final da = a.dateEcheance, dbb = b.dateEcheance;
    if (da != null && dbb != null) {
      final d = da.compareTo(dbb);
      if (d != 0) return d;
    } else if (da != null || dbb != null) {
      return da != null ? -1 : 1; // sans date en dernier
    }
    return (a.kmEcheance ?? 1 << 31).compareTo(b.kmEcheance ?? 1 << 31);
  }

  Future<Echeance?> echeance(String id) async {
    final db = await _ouvrirBase();
    final l = await db.query(Tables.echeance, where: 'id = ?', whereArgs: [id]);
    return l.isEmpty ? null : Echeance.fromMap(l.first);
  }

  /// Crée une échéance. Il faut au moins une date OU un kilométrage limite.
  Future<Echeance> creer({
    required String vehiculeId,
    required String typeEcheanceId,
    DateTime? dateEcheance,
    int? kmEcheance,
    int? intervalleMois,
    int? intervalleKm,
    List<int> delaisRappel = Echeance.delaisRappelParDefaut,
    String? note,
  }) async {
    _verifierSeuil(dateEcheance, kmEcheance);
    final db = await _ouvrirBase();
    final kmActuel = await _kmVehicule(db, vehiculeId);
    final e = Echeance(
      id: _uuid.v4(),
      vehiculeId: vehiculeId,
      typeEcheanceId: typeEcheanceId,
      dateEcheance: dateEcheance == null ? null : jourSeul(dateEcheance),
      kmEcheance: kmEcheance,
      intervalleMois: intervalleMois,
      intervalleKm: intervalleKm,
      delaisRappel: _trierRappels(delaisRappel),
      note: _texteOuNull(note),
      statut: calculerStatut(
        dateEcheance: dateEcheance,
        kmEcheance: kmEcheance,
        kmActuel: kmActuel,
        aujourdhui: _maintenant(),
      ),
    );
    await db.insert(Tables.echeance, e.toMap());
    return e;
  }

  /// Enregistre les modifications d'une échéance (statut recalculé).
  Future<Echeance> modifier(Echeance e) async {
    _verifierSeuil(e.dateEcheance, e.kmEcheance);
    final db = await _ouvrirBase();
    final statut = statutActuel(
      e,
      kmActuel: await _kmVehicule(db, e.vehiculeId),
      aujourdhui: _maintenant(),
    );
    final aJour = Echeance(
      id: e.id,
      vehiculeId: e.vehiculeId,
      typeEcheanceId: e.typeEcheanceId,
      dateEcheance: e.dateEcheance == null ? null : jourSeul(e.dateEcheance!),
      kmEcheance: e.kmEcheance,
      intervalleMois: e.intervalleMois,
      intervalleKm: e.intervalleKm,
      delaisRappel: _trierRappels(e.delaisRappel),
      statut: statut,
      note: _texteOuNull(e.note),
      googleEventId: e.googleEventId,
    );
    final n = await db.update(
      Tables.echeance,
      aJour.toMap(),
      where: 'id = ?',
      whereArgs: [e.id],
    );
    if (n == 0) throw StateError('Échéance introuvable.');
    return aJour;
  }

  /// Supprime une échéance. Ses interventions sont conservées dans l'historique.
  Future<void> supprimer(String id) async {
    final db = await _ouvrirBase();
    await db.delete(Tables.echeance, where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // Clôture (« Marquer comme faite »)
  // ---------------------------------------------------------------------------

  /// Marque l'échéance comme faite, enregistre l'intervention et crée
  /// automatiquement l'échéance suivante si elle est récurrente.
  /// Tout est fait dans une transaction : soit tout réussit, soit rien.
  /// Renvoie l'échéance suivante créée (ou `null`).
  Future<Echeance?> cloturer(
    String echeanceId, {
    required DateTime date,
    int? kilometrage,
    double? montant,
    String? prestataire,
    String? note,
  }) async {
    if (kilometrage != null && kilometrage < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }
    final db = await _ouvrirBase();
    return db.transaction((txn) async {
      final l = await txn.query(
        Tables.echeance,
        where: 'id = ?',
        whereArgs: [echeanceId],
      );
      if (l.isEmpty) throw StateError('Échéance introuvable.');
      final e = Echeance.fromMap(l.first);
      if (e.statut == StatutEcheance.faite) {
        throw StateError('Cette échéance est déjà marquée comme faite.');
      }

      await txn.insert(Tables.intervention, {
        'id': _uuid.v4(),
        'vehiculeId': e.vehiculeId,
        'echeanceId': e.id,
        'date': dateVersTexte(date),
        'kilometrage': kilometrage,
        'montant': montant,
        'prestataire': _texteOuNull(prestataire),
        'note': _texteOuNull(note),
      });
      if (kilometrage != null) {
        await txn.insert(Tables.releveKilometrique, {
          'id': _uuid.v4(),
          'vehiculeId': e.vehiculeId,
          'date': date.toIso8601String(),
          'kilometrage': kilometrage,
          'source': 'intervention',
        });
        final kilometrageActuel = await _kmVehicule(txn, e.vehiculeId);
        if (kilometrageActuel != null && kilometrage > kilometrageActuel) {
          await txn.update(
            Tables.vehicule,
            {'kilometrageActuel': kilometrage},
            where: 'id = ?',
            whereArgs: [e.vehiculeId],
          );
        }
      }
      await txn.update(
        Tables.echeance,
        {'statut': StatutEcheance.faite.code},
        where: 'id = ?',
        whereArgs: [e.id],
      );

      // TODO(intégration semaine 7) : créer la Dépense correspondante (Arwa).

      final p = calculerProchaine(e, dateFaite: date, kmFait: kilometrage);
      if (p == null) return null;

      final kmVehicule = await _kmVehicule(txn, e.vehiculeId);
      final kmConnus = [kmVehicule, kilometrage].whereType<int>();
      final suivante = Echeance(
        id: _uuid.v4(),
        vehiculeId: e.vehiculeId,
        typeEcheanceId: e.typeEcheanceId,
        dateEcheance: p.date,
        kmEcheance: p.km,
        intervalleMois: e.intervalleMois,
        intervalleKm: e.intervalleKm,
        delaisRappel: e.delaisRappel,
        note: e.note,
        statut: calculerStatut(
          dateEcheance: p.date,
          kmEcheance: p.km,
          kmActuel: kmConnus.isEmpty ? null : kmConnus.reduce(max),
          aujourdhui: _maintenant(),
        ),
      );
      await txn.insert(Tables.echeance, suivante.toMap());
      return suivante;
    });
  }

  // ---------------------------------------------------------------------------
  // Historique des interventions
  // ---------------------------------------------------------------------------

  Future<List<Intervention>> interventions({String? vehiculeId}) async {
    final db = await _ouvrirBase();
    final lignes = await db.rawQuery('''
      SELECT i.*, t.libelle AS typeLibelle, v.nom AS vehiculeNom
      FROM ${Tables.intervention} i
      LEFT JOIN ${Tables.echeance} e ON e.id = i.echeanceId
      LEFT JOIN ${Tables.typeEcheance} t ON t.id = e.typeEcheanceId
      LEFT JOIN ${Tables.vehicule} v ON v.id = i.vehiculeId
      ${vehiculeId == null ? '' : 'WHERE i.vehiculeId = ?'}
      ORDER BY i.date DESC
    ''', vehiculeId == null ? null : [vehiculeId]);
    return lignes.map(Intervention.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // Développement uniquement
  // ---------------------------------------------------------------------------

  /// Crée un véhicule de démonstration pour tester le module tant que le
  /// module Véhicules (Maram) n'est pas prêt. À SUPPRIMER à l'intégration.
  Future<void> creerVehiculeDeDemo() async {
    final db = await _ouvrirBase();
    await db.insert(Tables.vehicule, {
      'id': _uuid.v4(),
      'nom': 'Voiture de démo',
      'marque': 'Renault',
      'modele': 'Clio 4',
      'immatriculation': 'DEMO ${Random().nextInt(9000) + 1000}',
      'carburant': 'essence',
      'kilometrageActuel': 84500,
      'dateCreation': _maintenant().toIso8601String(),
    });
  }

  // ---------------------------------------------------------------------------

  static void _verifierSeuil(DateTime? date, int? km) {
    if (date == null && km == null) {
      throw ArgumentError('Indiquez une date limite ou un kilométrage limite.');
    }
  }

  static List<int> _trierRappels(List<int> rappels) =>
      (rappels.toSet().toList()..sort((a, b) => b.compareTo(a)));

  static String? _texteOuNull(String? t) =>
      (t == null || t.trim().isEmpty) ? null : t.trim();
}
