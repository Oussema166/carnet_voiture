import 'package:carnet_voiture/features/vehicules/data/document_repository.dart';
import 'package:carnet_voiture/features/vehicules/data/releve_repository.dart';
import 'package:carnet_voiture/features/vehicules/data/vehicule_repository.dart';
import 'package:carnet_voiture/features/vehicules/logic/enums.dart';
import 'package:carnet_voiture/features/vehicules/models/releve_kilometrique.dart';
import 'package:carnet_voiture/features/vehicules/services/image_compressor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/base_memoire.dart';

class RecordingImageCompressor extends ImageCompressor {
  final deletedPaths = <String>[];

  @override
  Future<void> deleteGenerated(String path) async => deletedPaths.add(path);
}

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
    expect(vehicle.immatriculation, '123 TU 4567');
    expect((await vehicles.vehiculeActif())?.id, vehicle.id);

    await readings.creer(vehiculeId: vehicle.id, kilometrage: 50100);
    expect((await readings.historique(vehicle.id)).length, 2);

    final document = await documents.creer(
      vehiculeId: vehicle.id,
      typeDocument: DocumentType.assurance,
      titre: 'Assurance',
      cheminsFichiers: ['/tmp/a.jpg'],
    );
    expect((await documents.documents(vehiculeId: vehicle.id)).length, 1);
    await documents.modifier(document.copyWithTitle('Assurance renouvelée'));
    expect(
      (await documents.documents(vehiculeId: vehicle.id)).single.titre,
      'Assurance renouvelée',
    );

    await vehicles.supprimer(vehicle.id);
    expect(await readings.historique(vehicle.id), isEmpty);
    expect(await documents.documents(vehiculeId: vehicle.id), isEmpty);
    expect(await vehicles.vehiculeActif(), isNull);
  });

  test('normalise et impose l’unicité de l’immatriculation', () async {
    await vehicles.creer(
      nom: 'Première',
      immatriculation: '111   tu 1111',
    );
    expect(
      () => vehicles.creer(
        nom: 'Doublon',
        immatriculation: '111 TU 1111',
      ),
      throwsA(isA<DatabaseException>()),
    );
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

  test(
      'un relevé daté dans le passé ne change pas le courant; supprimer '
      'le dernier rétablit le précédent', () async {
    final vehicle = await vehicles.creer(
      nom: 'Historique',
      immatriculation: 'HIST 1',
      kilometrageActuel: 100,
    );
    await readings.creer(
      vehiculeId: vehicle.id,
      kilometrage: 80,
      date: DateTime(2020, 1, 1),
    );
    expect((await vehicles.vehicule(vehicle.id))!.kilometrageActuel, 100);
    final oldReading = (await readings.historique(vehicle.id)).first;
    await readings.modifier(
      ReleveKilometrique(
        id: oldReading.id,
        vehiculeId: oldReading.vehiculeId,
        date: oldReading.date,
        kilometrage: 75,
        source: oldReading.source,
      ),
    );
    expect((await vehicles.vehicule(vehicle.id))!.kilometrageActuel, 100);

    final latest = await readings.creer(
      vehiculeId: vehicle.id,
      kilometrage: 150,
      date: DateTime.now().add(const Duration(days: 1)),
    );
    expect((await vehicles.vehicule(vehicle.id))!.kilometrageActuel, 150);
    final corrected = ReleveKilometrique(
      id: latest.id,
      vehiculeId: latest.vehiculeId,
      date: latest.date,
      kilometrage: 140,
      source: latest.source,
    );
    expect(() => readings.modifier(corrected), throwsArgumentError);
    await readings.modifier(corrected, confirmationKmInferieur: true);
    expect((await vehicles.vehicule(vehicle.id))!.kilometrageActuel, 140);
    await readings.supprimer(latest.id);
    expect((await vehicles.vehicule(vehicle.id))!.kilometrageActuel, 100);
  });

  test('les documents conservent leurs métadonnées et le filtre par type',
      () async {
    final vehicle = await vehicles.creer(
      nom: 'Documents',
      immatriculation: 'DOC 1',
    );
    final document = await documents.creer(
      vehiculeId: vehicle.id,
      typeDocument: DocumentType.assurance,
      titre: 'Police',
      cheminsFichiers: ['/tmp/recto.jpg', '/tmp/verso.jpg'],
      dateExpiration: DateTime(2027, 12, 31),
    );
    expect(
      (await documents.documents(
        vehiculeId: vehicle.id,
        type: DocumentType.assurance,
      ))
          .single
          .cheminsFichiers,
      ['/tmp/recto.jpg', '/tmp/verso.jpg'],
    );
    await documents.modifier(
      document.copyWithDetails(
        title: 'Carte mise à jour',
        type: DocumentType.carteGrise,
        expiration: null,
      ),
    );
    final updated = await documents.document(document.id);
    expect(updated?.titre, 'Carte mise à jour');
    expect(updated?.typeDocument, DocumentType.carteGrise);
    expect(updated?.dateExpiration, isNull);
    expect(updated?.cheminsFichiers, ['/tmp/recto.jpg', '/tmp/verso.jpg']);
    expect(
      await documents.documents(
        vehiculeId: vehicle.id,
        type: DocumentType.assurance,
      ),
      isEmpty,
    );
    await documents.supprimer(document.id);
    expect(await documents.document(document.id), isNull);
  });

  test('supprimer un véhicule efface aussi ses fichiers documentaires',
      () async {
    final vehicle = await vehicles.creer(
      nom: 'Cascade documents',
      immatriculation: 'CASCADE 1',
    );
    const path = r'C:\app\documents\vehicule_documents\carte.jpg';
    await documents.creer(
      vehiculeId: vehicle.id,
      typeDocument: DocumentType.carteGrise,
      titre: 'Carte grise',
      cheminsFichiers: [path],
    );
    final files = RecordingImageCompressor();
    final repository = VehiculeRepository(
      ouvrirBase: () async => db,
      imageCompressor: files,
    );

    await repository.supprimer(vehicle.id);

    expect(files.deletedPaths, [path]);
  });

  test('remplacer ou supprimer un document nettoie les anciennes pages',
      () async {
    final vehicle = await vehicles.creer(
      nom: 'Pages',
      immatriculation: 'PAGES 1',
    );
    const root = r'C:\app\documents\vehicule_documents';
    final oldPages = [
      p.join(root, 'ancienne-1.jpg'),
      p.join(root, 'ancienne-2.jpg'),
    ];
    final newPage = p.join(root, 'nouvelle.jpg');
    final document = await documents.creer(
      vehiculeId: vehicle.id,
      typeDocument: DocumentType.assurance,
      titre: 'Assurance',
      cheminsFichiers: oldPages,
    );
    final files = RecordingImageCompressor();
    final repository = DocumentRepository(
      ouvrirBase: () async => db,
      imageCompressor: files,
    );
    await repository.modifier(
      document.copyWithPaths([newPage]),
    );
    expect(files.deletedPaths, oldPages);
    await repository.supprimer(document.id);
    expect(files.deletedPaths, [...oldPages, newPage]);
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
