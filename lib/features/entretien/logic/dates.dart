import 'dart:math';

String _deuxChiffres(int n) => n.toString().padLeft(2, '0');

/// Date seule au format stocké en base : `2027-03-12`.
String dateVersTexte(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_deuxChiffres(d.month)}-${_deuxChiffres(d.day)}';

/// Supprime l'heure : 12/03/2027 15:40 -> 12/03/2027 00:00.
DateTime jourSeul(DateTime d) => DateTime(d.year, d.month, d.day);

/// Nombre de jours entre deux dates (sans tenir compte de l'heure).
/// Positif si [a] est après [de].
int joursEntre(DateTime de, DateTime a) => DateTime.utc(a.year, a.month, a.day)
    .difference(DateTime.utc(de.year, de.month, de.day))
    .inDays;

/// Ajoute [mois] à une date en restant dans le bon mois :
/// 31/01 + 1 mois = 28/02 (ou 29/02 les années bissextiles).
DateTime ajouterMois(DateTime d, int mois) {
  final total = d.year * 12 + (d.month - 1) + mois;
  final annee = total ~/ 12;
  final mois1a12 = total % 12 + 1;
  final dernierJour = DateTime(annee, mois1a12 + 1, 0).day;
  return DateTime(annee, mois1a12, min(d.day, dernierJour));
}

/// Affichage : 12/03/2027.
String formatDate(DateTime d) =>
    '${_deuxChiffres(d.day)}/${_deuxChiffres(d.month)}/${d.year}';
