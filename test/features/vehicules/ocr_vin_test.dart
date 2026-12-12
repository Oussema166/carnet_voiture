import 'package:carnet_voiture/features/vehicules/services/ocr_service.dart';
import 'package:carnet_voiture/features/vehicules/services/vin_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parse les candidats du compteur', () {
    final candidates = OcrService.parseOdometerCandidates(
      'ODO 045 230 km\nTRIP 1 240\nTEMP 22\nODO 78 450.5',
    );
    expect(candidates, contains(45230));
    expect(candidates, isNot(contains(1240)));
    expect(candidates, isNot(contains(78450)));
  });

  test('parse les formats de date de document', () {
    expect(
      OcrService.parseExpirationDate('Expiration 31/12/2027'),
      DateTime(2027, 12, 31),
    );
    expect(OcrService.parseExpirationDate('2028-03-15'), DateTime(2028, 3, 15));
    expect(OcrService.parseExpirationDate('31/02/2028'), isNull);
  });

  test('extrait les informations utiles d’une assurance', () {
    const text = '''
      ASSUREUR: STAR
      N° de police: AB-12345
      Immatriculation: 123 TU 4567
      Expiration: 31/12/2027
    ''';
    expect(OcrService.parseInsurer(text), 'STAR');
    expect(OcrService.parsePolicyNumber(text), 'AB-12345');
    expect(OcrService.parsePlate(text), '123 TU 4567');
    expect(OcrService.parseExpirationDate(text), DateTime(2027, 12, 31));
  });

  test('valide un VIN', () {
    expect(VinService.validVin('1HGCM82633A004352'), isTrue);
    expect(VinService.validVin('123'), isFalse);
  });

  test('parse hors ligne la réponse NHTSA', () {
    final result = VinDecodeResult.parseJson({
      'Results': [
        {'Variable': 'Make', 'Value': 'Honda'},
        {'Variable': 'Model', 'Value': 'Accord'},
        {'Variable': 'Model Year', 'Value': '2003'},
        {'Variable': 'Fuel Type - Primary', 'Value': 'Gasoline'},
      ],
    });
    expect(result.marque, 'Honda');
    expect(result.modele, 'Accord');
    expect(result.annee, 2003);
  });
}
