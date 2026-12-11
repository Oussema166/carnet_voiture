import 'package:carnet_voiture/features/entretien/logic/dates.dart';
import 'package:carnet_voiture/features/entretien/logic/echeance_logic.dart';
import 'package:carnet_voiture/features/entretien/models/echeance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final aujourdhui = DateTime(2026, 12, 11, 15, 30);

  group('ajouterMois', () {
    test('cas simple', () {
      expect(ajouterMois(DateTime(2026, 3, 15), 12), DateTime(2027, 3, 15));
    });
    test('passage d\'année', () {
      expect(ajouterMois(DateTime(2026, 11, 10), 3), DateTime(2027, 2, 10));
    });
    test('fin de mois : 31 janvier + 1 mois = 28 février', () {
      expect(ajouterMois(DateTime(2027, 1, 31), 1), DateTime(2027, 2, 28));
    });
    test('année bissextile', () {
      expect(ajouterMois(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
      expect(ajouterMois(DateTime(2028, 2, 29), 12), DateTime(2029, 2, 28));
    });
  });

  group('joursEntre', () {
    test('ignore l\'heure', () {
      expect(joursEntre(aujourdhui, DateTime(2026, 12, 12)), 1);
      expect(joursEntre(aujourdhui, DateTime(2026, 12, 11)), 0);
      expect(joursEntre(aujourdhui, DateTime(2026, 12, 1)), -10);
    });
  });

  group('calculerStatut', () {
    StatutEcheance statut({DateTime? date, int? km, int? kmActuel}) =>
        calculerStatut(
          dateEcheance: date,
          kmEcheance: km,
          kmActuel: kmActuel,
          aujourdhui: aujourdhui,
        );

    test('date lointaine : à jour', () {
      expect(statut(date: DateTime(2027, 6, 1)), StatutEcheance.aJour);
    });
    test('date dans 30 jours ou moins : bientôt', () {
      expect(statut(date: DateTime(2027, 1, 10)), StatutEcheance.bientot);
    });
    test('le jour même : bientôt (pas encore en retard)', () {
      expect(statut(date: DateTime(2026, 12, 11)), StatutEcheance.bientot);
    });
    test('date passée : en retard', () {
      expect(statut(date: DateTime(2026, 12, 10)), StatutEcheance.enRetard);
    });
    test('km : reste plus de 1 000 km : à jour', () {
      expect(statut(km: 90000, kmActuel: 85000), StatutEcheance.aJour);
    });
    test('km : reste 1 000 km ou moins : bientôt', () {
      expect(statut(km: 90000, kmActuel: 89000), StatutEcheance.bientot);
    });
    test('km atteint : en retard', () {
      expect(statut(km: 90000, kmActuel: 90000), StatutEcheance.enRetard);
    });
    test('date OU km : le premier seuil atteint l\'emporte', () {
      expect(
        statut(date: DateTime(2027, 6, 1), km: 90000, kmActuel: 90500),
        StatutEcheance.enRetard,
      );
      expect(
        statut(date: DateTime(2026, 12, 20), km: 150000, kmActuel: 85000),
        StatutEcheance.bientot,
      );
    });
    test('km inconnu : seule la date compte', () {
      expect(statut(date: DateTime(2027, 6, 1), km: 90000),
          StatutEcheance.aJour);
    });
  });

  group('calculerProchaine', () {
    Echeance echeance({
      DateTime? date,
      int? km,
      int? intervalleMois,
      int? intervalleKm,
    }) =>
        Echeance(
          id: 'e',
          vehiculeId: 'v',
          typeEcheanceId: 't',
          dateEcheance: date,
          kmEcheance: km,
          intervalleMois: intervalleMois,
          intervalleKm: intervalleKm,
        );

    test('assurance annuelle : date prévue + 12 mois', () {
      final p = calculerProchaine(
        echeance(date: DateTime(2026, 12, 31), intervalleMois: 12),
        dateFaite: DateTime(2026, 12, 20),
      );
      expect(p!.date, DateTime(2027, 12, 31));
      expect(p.km, isNull);
    });

    test('vidange : km relevé + 10 000 et date + 12 mois', () {
      final p = calculerProchaine(
        echeance(km: 90000, intervalleMois: 12, intervalleKm: 10000),
        dateFaite: DateTime(2026, 12, 11),
        kmFait: 89200,
      );
      expect(p!.km, 99200);
      expect(p.date, DateTime(2027, 12, 11));
    });

    test('km non relevé : km prévu + intervalle', () {
      final p = calculerProchaine(
        echeance(km: 90000, intervalleKm: 10000),
        dateFaite: DateTime(2026, 12, 11),
      );
      expect(p!.km, 100000);
    });

    test('sans récurrence : pas d\'échéance suivante', () {
      expect(
        calculerProchaine(echeance(date: DateTime(2026, 12, 31)),
            dateFaite: DateTime(2026, 12, 11)),
        isNull,
      );
    });
  });

  group('affichage', () {
    test('formatKm', () {
      expect(formatKm(85000), '85 000 km');
      expect(formatKm(999), '999 km');
      expect(formatKm(1250000), '1 250 000 km');
    });
    test('formatMontant', () {
      expect(formatMontant(60.5), '60,500 DT');
    });
    test('decrireEcheance', () {
      final e = Echeance(
        id: 'e',
        vehiculeId: 'v',
        typeEcheanceId: 't',
        dateEcheance: DateTime(2026, 12, 21),
        kmEcheance: 90000,
      );
      expect(decrireEcheance(e, kmActuel: 87700, aujourdhui: aujourdhui), [
        'Le 21/12/2026 · dans 10 j',
        'À 90 000 km · reste 2 300 km',
      ]);
    });
  });
}
