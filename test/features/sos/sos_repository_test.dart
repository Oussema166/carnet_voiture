
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:carnet_voiture/features/sos/data/sos_repository.dart';

import '../../helpers/base_memoire.dart';

void main() {
  late Database db;
  late SosRepository repository;

  setUp(() async {
    db = await ouvrirBaseDeTest();
    repository = SosRepository(
      ouvrirBase: () async => db,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SosRepository - Contacts d urgence', () {
    test('Ajouter un contact', () async {
      final id = await repository.ajouterContact(
        nom: 'Ahmed',
        telephone: '22123456',
        type: 'proche',
        prioritaire: true,
        note: 'Frère',
      );

      final contacts = await repository.obtenirContacts();

      expect(contacts.any((c) => c.id == id), isTrue);

      final contact = contacts.firstWhere((c) => c.id == id);
      expect(contact.nom, 'Ahmed');
      expect(contact.telephone, '22123456');
      expect(contact.estPrioritaire, isTrue);
      expect(contact.note, 'Frère');
    });

    test('Modifier un contact', () async {
      final id = await repository.ajouterContact(
        nom: 'Ahmed',
        telephone: '22123456',
        type: 'proche',
      );

      final contacts = await repository.obtenirContacts();
      final contact = contacts.firstWhere((c) => c.id == id);

      await repository.modifierContact(
        contact.copyWith(
          nom: 'Mohamed',
          telephone: '99111222',
          prioritaire: 1,
        ),
      );

      final actualises = await repository.obtenirContacts();
      final modifie = actualises.firstWhere((c) => c.id == id);

      expect(modifie.nom, 'Mohamed');
      expect(modifie.telephone, '99111222');
      expect(modifie.estPrioritaire, isTrue);
    });

    test('Supprimer un contact personnel', () async {
      final id = await repository.ajouterContact(
        nom: 'Ahmed',
        telephone: '22123456',
        type: 'proche',
      );

      await repository.supprimerContact(id);

      final contacts = await repository.obtenirContacts();

      expect(contacts.any((c) => c.id == id), isFalse);
    });

    test('Ne pas supprimer un contact officiel', () async {
      final contacts = await repository.obtenirContacts();

      final officiels = contacts
          .where((c) => c.type == 'officiel')
          .toList();

      expect(officiels, isNotEmpty);

      final officiel = officiels.first;

      expect(
            () => repository.supprimerContact(officiel.id),
        throwsA(isA<Exception>()),
      );

      final apresSuppression = await repository.obtenirContacts();

      expect(
        apresSuppression.any((c) => c.id == officiel.id),
        isTrue,
      );
    });
  });
}
