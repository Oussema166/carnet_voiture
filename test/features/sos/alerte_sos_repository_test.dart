
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:carnet_voiture/features/sos/data/alerte_sos_repository.dart';

import '../../helpers/base_memoire.dart';

void main() {
  late Database db;
  late AlerteSosRepository repository;

  setUp(() async {
    db = await ouvrirBaseDeTest();
    repository = AlerteSosRepository(
      ouvrirBase: () async => db,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('AlerteSosRepository', () {
    test('Enregistrer une alerte SOS manuelle', () async {
      final id = await repository.enregistrerAlerte(
        declencheur: 'manuel',
        latitude: 36.8065,
        longitude: 10.1815,
        contactsPrevenus: ['contact1', 'contact2'],
      );

      final alerte = await repository.obtenirAlerte(id);

      expect(alerte, isNotNull);
      expect(alerte!.declencheur, 'manuel');
      expect(alerte.latitude, 36.8065);
      expect(alerte.longitude, 10.1815);
      expect(alerte.contactsPrevenus, ['contact1', 'contact2']);
      expect(alerte.statut, 'envoyee');
    });

    test('Enregistrer une alerte après un choc', () async {
      final id = await repository.enregistrerAlerte(
        declencheur: 'choc',
      );

      final alerte = await repository.obtenirAlerte(id);

      expect(alerte, isNotNull);
      expect(alerte!.declencheur, 'choc');
    });

    test('Afficher l historique des alertes', () async {
      await repository.enregistrerAlerte(
        declencheur: 'manuel',
      );

      await repository.enregistrerAlerte(
        declencheur: 'choc',
      );

      final historique = await repository.obtenirHistorique();

      expect(historique.length, 2);
      expect(
        historique.first.dateHeure.isAfter(
          historique.last.dateHeure,
        ) ||
            historique.first.dateHeure.isAtSameMomentAs(
              historique.last.dateHeure,
            ),
        isTrue,
      );
    });

    test('Annuler une alerte', () async {
      final id = await repository.enregistrerAlerte(
        declencheur: 'manuel',
      );

      await repository.annulerAlerte(id);

      final alerte = await repository.obtenirAlerte(id);

      expect(alerte, isNotNull);
      expect(alerte!.statut, 'annulee');
      expect(alerte.estAnnulee, isTrue);
    });

    test('Refuser un déclencheur invalide', () async {
      expect(
            () => repository.enregistrerAlerte(
          declencheur: 'automatique',
        ),
        throwsArgumentError,
      );
    });
  });
}
