
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'package:carnet_voiture/features/sos/services/detecteur_choc.dart';

void main() {
  group('DetecteurChoc', () {
    late StreamController<AccelerometerEvent> controleur;
    late DateTime maintenant;
    late int nombreAlertes;
    late DetecteurChoc detecteur;

    setUp(() {
      controleur = StreamController<AccelerometerEvent>();
      maintenant = DateTime(2026, 12, 12, 14, 0);
      nombreAlertes = 0;

      detecteur = DetecteurChoc(
        onChoc: () => nombreAlertes++,
        seuilAcceleration: 25,
        delaiEntreAlertes: const Duration(seconds: 10),
        fluxAccelerometre: () => controleur.stream,
        maintenant: () => maintenant,
      );

      detecteur.demarrer();
    });

    tearDown(() async {
      await detecteur.dispose();
      await controleur.close();
    });

    test('Un choc dépassant le seuil déclenche une alerte', () async {
      controleur.add(
        AccelerometerEvent(30, 0, 0, maintenant),
      );

      await Future<void>.delayed(Duration.zero);

      expect(nombreAlertes, 1);
    });

    test('Une accélération faible ne déclenche pas d’alerte', () async {
      controleur.add(
        AccelerometerEvent(5, 3, 2, maintenant),
      );

      await Future<void>.delayed(Duration.zero);

      expect(nombreAlertes, 0);
    });

    test('Deux chocs rapprochés ne déclenchent pas deux alertes', () async {
      controleur.add(
        AccelerometerEvent(30, 0, 0, maintenant),
      );

      await Future<void>.delayed(Duration.zero);

      maintenant = maintenant.add(const Duration(seconds: 3));

      controleur.add(
        AccelerometerEvent(35, 0, 0, maintenant),
      );

      await Future<void>.delayed(Duration.zero);

      expect(nombreAlertes, 1);
    });

    test('Un nouveau choc après le délai déclenche une alerte', () async {
      controleur.add(
        AccelerometerEvent(30, 0, 0, maintenant),
      );

      await Future<void>.delayed(Duration.zero);

      maintenant = maintenant.add(const Duration(seconds: 11));

      controleur.add(
        AccelerometerEvent(30, 0, 0, maintenant),
      );

      await Future<void>.delayed(Duration.zero);

      expect(nombreAlertes, 2);
    });
  });
}
