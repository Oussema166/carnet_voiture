import 'package:carnet_voiture/features/vehicules/data/document_repository.dart';
import 'package:carnet_voiture/features/vehicules/data/releve_repository.dart';
import 'package:carnet_voiture/features/vehicules/data/vehicule_repository.dart';
import 'package:carnet_voiture/features/vehicules/logic/enums.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/base_memoire.dart';

void main() {
  late Database db;
  late VehiculeRepository vehicles;
  late ReleveRepository readings;
  late DocumentRepository documents;

  setUp(() async {
    db = await ouvrirBaseDeTest();
    vehicles = VehiculeRepository(ouvrirBase: () async => db);
    readings = ReleveRepository(ouvrirBase: () async => db);
    documents = DocumentRepository(ouvrirBase: () async => db);
  });

  tearDown(() async => db.close());

  test('CRUD véhicule, relevé et document', () async {
    final vehicle = await vehicles.creer(
      nom: 'Voiture principale',
      immatriculation: '123 TU 4567',
      kilometrageActuel: 50000,
    );
    expect((await vehicles.lister()).single.id, vehicle.id);
    expect((await vehicles.vehiculeActif())?.id, vehicle.id);

    await readings.creer(vehiculeId: vehicle.id, kilometrage: 50100);
    expect((await readings.historique(vehicle.id)).length, 2);

    await documents.creer(
      vehiculeId: vehicle.id,
      typeDocument: DocumentType.assurance,
      titre: 'Assurance',
      cheminsFichiers: ['/tmp/a.jpg'],
    );
    expect((await documents.documents(vehiculeId: vehicle.id)).length, 1);

    await vehicles.supprimer(vehicle.id);
    expect(await readings.historique(vehicle.id), isEmpty);
  });

  test('relevé inférieur doit être confirmé', () async {
    final vehicle = await vehicles.creer(
      nom: 'Test',
      immatriculation: '1 TU 1',
      kilometrageActuel: 100,
    );
    expect(
      () => readings.creer(vehiculeId: vehicle.id, kilometrage: 90),
      throwsArgumentError,
    );
  });

  test('modifier le kilométrage ajoute un relevé et archiver change l’actif',
      () async {
    final first = await vehicles.creer(
      nom: 'Première',
      immatriculation: '111 tu 1111',
      kilometrageActuel: 100,
    );
    final second = await vehicles.creer(
      nom: 'Deuxième',
      immatriculation: '222 tu 2222',
      kilometrageActuel: 200,
    );
    await vehicles.setVehiculeActif(first.id);

    await vehicles.modifier(first.copyWith(kilometrageActuel: 150));
    expect((await readings.historique(first.id)).last.kilometrage, 150);

    await vehicles.archiver(first.id);
    expect((await vehicles.vehiculeActif())?.id, second.id);
    expect(await vehicles.vehicules(), hasLength(1));
    expect(await vehicles.vehicules(inclureArchives: true), hasLength(2));
  });
}
