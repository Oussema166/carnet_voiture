
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'package:carnet_voiture/features/sos/data/alerte_sos_repository.dart';
import 'package:carnet_voiture/features/sos/screens/sos_screen.dart';

class FauxAlerteSosRepository extends AlerteSosRepository {
  int nombreAlertes = 0;
  final List<String> declencheurs = [];

  @override
  Future<String> enregistrerAlerte({
    String? vehiculeId,
    double? latitude,
    double? longitude,
    required String declencheur,
    List<String> contactsPrevenus = const [],
  }) async {
    nombreAlertes++;
    declencheurs.add(declencheur);
    return 'alerte_test';
  }
}

void main() {
  late FauxAlerteSosRepository repository;

  setUp(() {
    repository = FauxAlerteSosRepository();
  });

  testWidgets('Confirmer SOS enregistre une alerte', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SosScreen(repository: repository)),
    );

    await tester.longPress(find.text('SOS'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmer'), findsOneWidget);

    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();

    expect(repository.nombreAlertes, 1);
    expect(repository.declencheurs, ['manuel']);
  });

  testWidgets('Annuler la confirmation ne crée pas d alerte', (
      tester,
      ) async {
    await tester.pumpWidget(
      MaterialApp(home: SosScreen(repository: repository)),
    );

    await tester.longPress(find.text('SOS'));
    await tester.pumpAndSettle();

    expect(find.text('Annuler'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(repository.nombreAlertes, 0);
  });

  testWidgets('Un choc affiche le compte à rebours', (tester) async {
    final controleur = StreamController<AccelerometerEvent>();

    await tester.pumpWidget(
      MaterialApp(
        home: SosScreen(
          repository: repository,
          fluxAccelerometre: () => controleur.stream,
        ),
      ),
    );

    controleur.add(
      AccelerometerEvent(30, 0, 0, DateTime.now()),
    );

    await tester.pump();
    await tester.pump();

    expect(find.text('Choc potentiel détecté !'), findsOneWidget);
    expect(find.text('30 secondes'), findsOneWidget);
    expect(repository.nombreAlertes, 0);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    unawaited(controleur.close());
  });

  testWidgets('Annuler le compte à rebours ne crée pas d alerte', (
      tester,
      ) async {
    final controleur = StreamController<AccelerometerEvent>();

    await tester.pumpWidget(
      MaterialApp(
        home: SosScreen(
          repository: repository,
          fluxAccelerometre: () => controleur.stream,
        ),
      ),
    );

    controleur.add(
      AccelerometerEvent(30, 0, 0, DateTime.now()),
    );

    await tester.pump();
    await tester.pump();

    expect(find.text('Choc potentiel détecté !'), findsOneWidget);

    final boutonAnnuler = find.text('Je vais bien - Annuler');

    await tester.ensureVisible(boutonAnnuler);
    await tester.pump();

    await tester.tap(boutonAnnuler);
    await tester.pumpAndSettle();

    expect(find.text('Choc potentiel détecté !'), findsNothing);
    expect(repository.nombreAlertes, 0);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    unawaited(controleur.close());
  });

  testWidgets(
    'Sans annulation, une alerte choc est enregistrée après 30 secondes',
        (tester) async {
      final controleur = StreamController<AccelerometerEvent>();

      await tester.pumpWidget(
        MaterialApp(
          home: SosScreen(
            repository: repository,
            fluxAccelerometre: () => controleur.stream,
          ),
        ),
      );

      controleur.add(
        AccelerometerEvent(30, 0, 0, DateTime.now()),
      );

      await tester.pump();
      await tester.pump();

      expect(find.text('Choc potentiel détecté !'), findsOneWidget);

      // Avance le temps virtuel de 30 secondes.
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();

      expect(find.text('Choc potentiel détecté !'), findsNothing);
      expect(repository.nombreAlertes, 1);
      expect(repository.declencheurs, ['choc']);

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      unawaited(controleur.close());
    },
  );
}
