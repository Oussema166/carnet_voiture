import 'package:carnet_voiture/features/entretien/data/entretien_repository.dart';
import 'package:carnet_voiture/features/entretien/screens/echeances_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/base_memoire.dart';

void main() {
  late Database db;
  late EntretienRepository repo;

  setUp(() async {
    db = await ouvrirBaseDeTest();
    repo = EntretienRepository(ouvrirBase: () async => db);
  });
  tearDown(() => db.close());

  /// La base est réelle (asynchrone) : on laisse le temps aux requêtes.
  Future<void> attendre(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
  }

  testWidgets('sans véhicule : message d\'aide', (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: EcheancesScreen(repository: repo)));
    await attendre(tester);
    expect(find.textContaining('Aucun véhicule'), findsOneWidget);
  });

  testWidgets('affiche les échéances avec leur statut', (tester) async {
    await tester.runAsync(() async {
      await insererVehicule(db, id: 'v1', kilometrage: 85000);
      await repo.creer(
          vehiculeId: 'v1',
          typeEcheanceId: 'type_vidange',
          kmEcheance: 85500);
    });

    await tester.pumpWidget(
        MaterialApp(home: EcheancesScreen(repository: repo)));
    await attendre(tester);

    expect(find.text('Vidange'), findsOneWidget);
    expect(find.text('À 85 500 km · reste 500 km'), findsOneWidget);
    // « Bientôt » : une fois dans les filtres, une fois sur la pastille.
    expect(find.text('Bientôt'), findsNWidgets(2));
  });
}
