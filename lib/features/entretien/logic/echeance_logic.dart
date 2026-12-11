import '../models/echeance.dart';
import 'dates.dart';

/// Une échéance passe « Bientôt » à 30 jours ou 1 000 km de sa limite.
const seuilBientotJours = 30;
const seuilBientotKm = 1000;

/// Statut d'une échéance non faite. Le premier seuil atteint (date OU km)
/// l'emporte.
StatutEcheance calculerStatut({
  DateTime? dateEcheance,
  int? kmEcheance,
  int? kmActuel,
  required DateTime aujourdhui,
}) {
  final jours =
      dateEcheance == null ? null : joursEntre(aujourdhui, dateEcheance);
  final kmRestants = (kmEcheance == null || kmActuel == null)
      ? null
      : kmEcheance - kmActuel;

  if ((jours != null && jours < 0) || (kmRestants != null && kmRestants <= 0)) {
    return StatutEcheance.enRetard;
  }
  if ((jours != null && jours <= seuilBientotJours) ||
      (kmRestants != null && kmRestants <= seuilBientotKm)) {
    return StatutEcheance.bientot;
  }
  return StatutEcheance.aJour;
}

/// Statut à afficher : une échéance faite le reste.
StatutEcheance statutActuel(
  Echeance e, {
  int? kmActuel,
  required DateTime aujourdhui,
}) {
  if (e.statut == StatutEcheance.faite) return StatutEcheance.faite;
  return calculerStatut(
    dateEcheance: e.dateEcheance,
    kmEcheance: e.kmEcheance,
    kmActuel: kmActuel,
    aujourdhui: aujourdhui,
  );
}

/// Date et/ou km de l'échéance suivante.
class ProchaineEcheance {
  const ProchaineEcheance({this.date, this.km});
  final DateTime? date;
  final int? km;
}

/// Calcule l'échéance suivante à la clôture, d'après la récurrence :
/// - date : date limite prévue + intervalle (garde le calendrier des contrats
///   comme l'assurance) ; si pas de date prévue, date de l'intervention + intervalle ;
/// - km : km relevé à l'intervention + intervalle (ex. vidange tous les 10 000 km) ;
///   à défaut, km limite prévu + intervalle.
/// Renvoie `null` si l'échéance n'a pas de récurrence.
ProchaineEcheance? calculerProchaine(
  Echeance e, {
  required DateTime dateFaite,
  int? kmFait,
}) {
  DateTime? date;
  int? km;

  final mois = e.intervalleMois;
  if (mois != null && mois > 0) {
    date = ajouterMois(jourSeul(e.dateEcheance ?? dateFaite), mois);
  }

  final intervalleKm = e.intervalleKm;
  final baseKm = kmFait ?? e.kmEcheance;
  if (intervalleKm != null && intervalleKm > 0 && baseKm != null) {
    km = baseKm + intervalleKm;
  }

  if (date == null && km == null) return null;
  return ProchaineEcheance(date: date, km: km);
}

/// Texte lisible : « Le 12/03/2027 · dans 45 j », « À 85 000 km · reste 2 300 km ».
List<String> decrireEcheance(
  Echeance e, {
  int? kmActuel,
  required DateTime aujourdhui,
}) {
  final lignes = <String>[];
  final faite = e.statut == StatutEcheance.faite;

  final date = e.dateEcheance;
  if (date != null) {
    final jours = joursEntre(aujourdhui, date);
    final detail = faite
        ? ''
        : jours == 0
            ? " · aujourd'hui"
            : jours > 0
                ? ' · dans $jours j'
                : ' · dépassée de ${-jours} j';
    lignes.add('Le ${formatDate(date)}$detail');
  }

  final km = e.kmEcheance;
  if (km != null) {
    var detail = '';
    if (!faite && kmActuel != null) {
      final reste = km - kmActuel;
      detail = reste > 0
          ? ' · reste ${formatKm(reste)}'
          : ' · dépassé de ${formatKm(-reste)}';
    }
    lignes.add('À ${formatKm(km)}$detail');
  }
  return lignes;
}

/// 85000 -> « 85 000 km ».
String formatKm(int km) => '${formatMilliers(km)} km';

String formatMilliers(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

/// 60.5 -> « 60,500 DT ».
String formatMontant(double m) =>
    '${m.toStringAsFixed(3).replaceAll('.', ',')} DT';
