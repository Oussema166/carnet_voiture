import 'package:carnet_voiture/main.dart';
import 'package:carnet_voiture/features/vehicules/models/parametres.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l\'accueil liste les 6 modules', (tester) async {
    await tester.pumpWidget(CarnetApp(
      loadSettings: () async => const ParametresVehicule(),
    ));

    for (final titre in [
      'Véhicules',
      'Entretien',
      'Constat amiable',
      'SOS et assistance',
      'Budget et dépenses',
      'Documents',
    ]) {
      expect(find.text(titre), findsOneWidget);
    }
  });
}
