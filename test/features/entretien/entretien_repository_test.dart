import 'package:carnet_voiture/core/database/tables.dart';
import 'package:carnet_voiture/features/entretien/data/entretien_repository.dart';
import 'package:carnet_voiture/features/entretien/models/echeance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/base_memoire.dart';

void main() {
  late Database db;
  late EntretienRepository repo;
  var maintenant = DateTime(2026, 12, 11, 10);

  setUp(() async {
    db = await ouvrirBaseDeTest();
    maintenant = DateTime(2026, 12, 11, 10);
    repo = EntretienRepository(
      ouvrirBase: () async => db,
      maintenant: () => maintenant,
    );
    await insererVehicule(db, id: 'v1', kilometrage: 85000);
    await insererVehicule(db, id: 'v2', kilometrage: 20000);
  });
  tearDown(() => db.close());

  test('le catalogue des types est disponible, « Autre » en dernier', () async {
    final types = await repo.typesEcheance();
    expect(types, hasLength(9));
    expect(types.last.code, 'AUTRE');
  });

  test('créer : le statut est calculé', () async {
    final e = await repo.creer(
      vehiculeId: 'v1',
      typeEcheanceId: 'type_vidange',
      kmEcheance: 85500,
    );
    expect(e.statut, StatutEcheance.bientot);
    expect((await repo.echeance(e.id))!.kmEcheance, 85500);
  });

  test('créer sans date ni km est refusé', () async {
    expect(
      () => repo.creer(vehiculeId: 'v1', typeEcheanceId: 'type_vidange'),
      throwsArgumentError,
    );
  });

  test('lister : filtre par véhicule et par statut, tri par urgence', () async {
    await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_assurance',
        dateEcheance: DateTime(2027, 6, 1));
    await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_vignette',
        dateEcheance: DateTime(2026, 12, 1));
    await repo.creer(
        vehiculeId: 'v2',
        typeEcheanceId: 'type_vidange',
        dateEcheance: DateTime(2026, 12, 20));

    final v1 = await repo.echeances(vehiculeId: 'v1');
    expect(
        v1.map((e) => e.typeEcheanceId), ['type_vignette', 'type_assurance']);
    expect(v1.first.statut, StatutEcheance.enRetard);

    final bientot = await repo.echeances(statut: StatutEcheance.bientot);
    expect(bientot.single.vehiculeId, 'v2');
  });

  test('les statuts sont mis à jour avec le temps', () async {
    final e = await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_assurance',
        dateEcheance: DateTime(2027, 3, 1));
    expect(e.statut, StatutEcheance.aJour);

    maintenant = DateTime(2027, 3, 2);
    final liste = await repo.echeances();
    expect(liste.single.statut, StatutEcheance.enRetard);
    // Et c'est enregistré en base (utile aux autres modules).
    final ligne = await db.query(Tables.echeance);
    expect(ligne.single['statut'], 'en_retard');
  });

  test('modifier', () async {
    final e = await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_assurance',
        dateEcheance: DateTime(2027, 6, 1));
    final m = await repo.modifier(Echeance(
      id: e.id,
      vehiculeId: 'v1',
      typeEcheanceId: 'type_assurance',
      dateEcheance: DateTime(2026, 12, 15),
      delaisRappel: const [7, 30, 7],
      note: '  STAR, police 123  ',
    ));
    expect(m.statut, StatutEcheance.bientot);
    expect(m.delaisRappel, [30, 7]);
    expect((await repo.echeance(e.id))!.note, 'STAR, police 123');
  });

  test('supprimer', () async {
    final e = await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_assurance',
        dateEcheance: DateTime(2027, 6, 1));
    await repo.supprimer(e.id);
    expect(await repo.echeances(), isEmpty);
  });

  group('clôturer', () {
    test('crée l\'intervention et l\'échéance suivante', () async {
      final e = await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_vidange',
        kmEcheance: 85500,
        intervalleMois: 12,
        intervalleKm: 10000,
        note: 'Garage Ali',
      );

      final suivante = await repo.cloturer(
        e.id,
        date: DateTime(2026, 12, 11),
        kilometrage: 85200,
        montant: 120.5,
        prestataire: 'Garage Ali',
      );

      expect((await repo.echeance(e.id))!.statut, StatutEcheance.faite);
      expect(suivante, isNotNull);
      expect(suivante!.kmEcheance, 95200);
      expect(suivante.dateEcheance, DateTime(2027, 12, 11));
      expect(suivante.statut, StatutEcheance.aJour);
      expect(suivante.note, 'Garage Ali');

      final historique = await repo.interventions(vehiculeId: 'v1');
      expect(historique.single.montant, 120.5);
      expect(historique.single.kilometrage, 85200);
      expect(historique.single.typeLibelle, 'Vidange');
      expect(historique.single.vehiculeNom, 'Véhicule v1');
      final readings = await db.query(
        Tables.releveKilometrique,
        where: 'vehiculeId = ?',
        whereArgs: ['v1'],
      );
      expect(readings.single['source'], 'intervention');
      expect(readings.single['kilometrage'], 85200);
      final vehicle = await db.query(
        Tables.vehicule,
        columns: ['kilometrageActuel'],
        where: 'id = ?',
        whereArgs: ['v1'],
      );
      expect(vehicle.single['kilometrageActuel'], 85200);
    });

    test('l’intervention ne fait pas baisser le kilométrage courant', () async {
      final e = await repo.creer(
        vehiculeId: 'v1',
        typeEcheanceId: 'type_autre',
        dateEcheance: DateTime(2026, 12, 20),
      );
      await repo.cloturer(
        e.id,
        date: DateTime(2026, 12, 11),
        kilometrage: 84000,
      );
      final vehicle = await db.query(
        Tables.vehicule,
        columns: ['kilometrageActuel'],
        where: 'id = ?',
        whereArgs: ['v1'],
      );
      expect(vehicle.single['kilometrageActuel'], 85000);
      final readings = await db.query(
        Tables.releveKilometrique,
        where: 'vehiculeId = ?',
        whereArgs: ['v1'],
      );
      expect(readings.single['source'], 'intervention');
      expect(readings.single['kilometrage'], 84000);
    });

    test('sans récurrence : pas d\'échéance suivante', () async {
      final e = await repo.creer(
          vehiculeId: 'v1',
          typeEcheanceId: 'type_autre',
          dateEcheance: DateTime(2026, 12, 20));
      final suivante = await repo.cloturer(e.id, date: DateTime(2026, 12, 11));
      expect(suivante, isNull);
      expect(await repo.echeances(), hasLength(1));
    });

    test('impossible de clôturer deux fois', () async {
      final e = await repo.creer(
          vehiculeId: 'v1',
          typeEcheanceId: 'type_autre',
          dateEcheance: DateTime(2026, 12, 20));
      await repo.cloturer(e.id, date: DateTime(2026, 12, 11));
      expect(() => repo.cloturer(e.id, date: DateTime(2026, 12, 11)),
          throwsStateError);
      expect(await repo.interventions(), hasLength(1));
    });

    test('supprimer l\'échéance garde l\'historique', () async {
      final e = await repo.creer(
          vehiculeId: 'v1',
          typeEcheanceId: 'type_autre',
          dateEcheance: DateTime(2026, 12, 20));
      await repo.cloturer(e.id, date: DateTime(2026, 12, 11), montant: 30);
      await repo.supprimer(e.id);
      expect(await repo.interventions(), hasLength(1));
    });
  });
}
