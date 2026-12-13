import 'package:carnet_voiture/features/vehicules/contracts/vehicle_contract.dart';
import 'package:carnet_voiture/features/vehicules/logic/enums.dart';
import 'package:carnet_voiture/features/vehicules/logic/mileage_logic.dart';
import 'package:carnet_voiture/features/vehicules/models/releve_kilometrique.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parse les groupements et chiffres arabes sans accepter les décimales',
      () {
    expect(MileageLogic.parseMileage('52 350'), 52350);
    expect(MileageLogic.parseMileage('٥٢ ٣٥٠'), 52350);
    expect(MileageLogic.parseMileage('52.350'), isNull);
    expect(MileageLogic.parseMileage('-100'), isNull);
  });

  test('calcule le rythme moyen sur 90 jours', () {
    final readings = [
      ReleveKilometrique(
        id: '1',
        vehiculeId: 'v1',
        date: DateTime(2026, 1, 1),
        kilometrage: 10000,
        source: MileageSource.manuel,
      ),
      ReleveKilometrique(
        id: '2',
        vehiculeId: 'v1',
        date: DateTime(2026, 2, 1),
        kilometrage: 10930,
        source: MileageSource.manuel,
      ),
    ];
    expect(
      MileageLogic.paceKmPerDay(readings, now: DateTime(2026, 2, 1)),
      closeTo(30, 0.01),
    );
  });

  test('utilise le dernier relevé antérieur si la fenêtre n’a qu’une mesure',
      () {
    final readings = [
      ReleveKilometrique(
        id: '1',
        vehiculeId: 'v1',
        date: DateTime(2025, 10, 4),
        kilometrage: 10000,
        source: MileageSource.manuel,
      ),
      ReleveKilometrique(
        id: '2',
        vehiculeId: 'v1',
        date: DateTime(2026, 2, 1),
        kilometrage: 12400,
        source: MileageSource.photo,
      ),
    ];
    expect(
      MileageLogic.paceKmPerDay(readings, now: DateTime(2026, 2, 1)),
      closeTo(20, 0.01),
    );
  });

  test('estime une date de seuil', () {
    final date = MileageLogic.estimateThresholdDate(
      currentKm: 50000,
      targetKm: 50100,
      kmPerDay: 20,
      now: DateTime(2026, 1, 1),
    );
    expect(date, DateTime(2026, 1, 6));
  });

  test('le DTO partagé expose la date estimée à partir du rythme', () {
    const profile = VehicleProfileDto(
      id: 'v1',
      plate: '123 TU 4567',
      name: 'Test',
      currentMileage: 50000,
      pace: MileagePace(kmPerDay: 20, windowDays: 90),
    );
    expect(
      profile.estimateMileageDeadline(50500, from: DateTime(2026, 1, 1)),
      DateTime(2026, 1, 26),
    );
  });

  test('refuse le kilométrage inférieur', () {
    expect(
      MileageLogic.validateLowerMileage(previousKm: 50000, newKm: 49999),
      isFalse,
    );
  });
}
