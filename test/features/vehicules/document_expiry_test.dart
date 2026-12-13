import 'package:carnet_voiture/features/vehicules/logic/document_expiry_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calcule les statuts de validité des documents', () {
    final now = DateTime(2027, 1, 1, 13);
    expect(
      DocumentExpiryLogic.status(
          hasDocument: false, expiration: null, now: now),
      DocumentExpiryStatus.missing,
    );
    expect(
      DocumentExpiryLogic.status(
          hasDocument: true, expiration: DateTime(2026, 12, 31), now: now),
      DocumentExpiryStatus.expired,
    );
    expect(
      DocumentExpiryLogic.status(
          hasDocument: true, expiration: DateTime(2027, 1, 20), now: now),
      DocumentExpiryStatus.expiring,
    );
  });

  test('programme les rappels à 30, 7, 1 et 0 jours', () {
    final now = DateTime(2027, 1, 1);
    final expiration = DateTime(2027, 2, 1);
    expect(
      DocumentExpiryLogic.scheduledReminders(expiration, now: now),
      [
        DateTime(2027, 1, 2),
        DateTime(2027, 1, 25),
        DateTime(2027, 1, 31),
        expiration
      ],
    );
  });
}
