import 'package:carnet_voiture/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l\'accueil liste les 6 modules', (tester) async {
    await tester.pumpWidget(const CarnetApp());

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
