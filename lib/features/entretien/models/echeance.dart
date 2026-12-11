import 'dart:convert';

import '../logic/dates.dart';

enum StatutEcheance {
  enRetard('en_retard', 'En retard'),
  bientot('bientot', 'Bientôt'),
  aJour('a_jour', 'À jour'),
  faite('faite', 'Faite');

  const StatutEcheance(this.code, this.libelle);

  /// Valeur stockée en base.
  final String code;

  /// Texte affiché.
  final String libelle;

  static StatutEcheance depuisCode(String code) =>
      values.firstWhere((s) => s.code == code, orElse: () => aJour);
}

/// Une échéance d'un véhicule : date limite et/ou kilométrage limite.
class Echeance {
  const Echeance({
    required this.id,
    required this.vehiculeId,
    required this.typeEcheanceId,
    this.dateEcheance,
    this.kmEcheance,
    this.intervalleMois,
    this.intervalleKm,
    this.delaisRappel = delaisRappelParDefaut,
    this.statut = StatutEcheance.aJour,
    this.note,
    this.googleEventId,
  });

  /// Rappels à J-30, J-7, J-1 et le jour J.
  static const delaisRappelParDefaut = [30, 7, 1, 0];

  final String id;
  final String vehiculeId;
  final String typeEcheanceId;
  final DateTime? dateEcheance;
  final int? kmEcheance;

  /// Récurrence : utilisée pour créer l'échéance suivante à la clôture.
  final int? intervalleMois;
  final int? intervalleKm;

  /// Jours avant l'échéance où une notification est envoyée.
  final List<int> delaisRappel;
  final StatutEcheance statut;

  /// Assureur, n° de police, garage...
  final String? note;

  /// Identifiant de l'événement Google Calendar (synchronisation, plus tard).
  final String? googleEventId;

  Echeance avecStatut(StatutEcheance nouveau) => Echeance(
        id: id,
        vehiculeId: vehiculeId,
        typeEcheanceId: typeEcheanceId,
        dateEcheance: dateEcheance,
        kmEcheance: kmEcheance,
        intervalleMois: intervalleMois,
        intervalleKm: intervalleKm,
        delaisRappel: delaisRappel,
        statut: nouveau,
        note: note,
        googleEventId: googleEventId,
      );

  Map<String, Object?> toMap() {
    final date = dateEcheance;
    return {
      'id': id,
      'vehiculeId': vehiculeId,
      'typeEcheanceId': typeEcheanceId,
      'dateEcheance': date == null ? null : dateVersTexte(date),
      'kmEcheance': kmEcheance,
      'intervalleMois': intervalleMois,
      'intervalleKm': intervalleKm,
      'delaisRappel': jsonEncode(delaisRappel),
      'statut': statut.code,
      'note': note,
      'googleEventId': googleEventId,
    };
  }

  factory Echeance.fromMap(Map<String, Object?> m) {
    final date = m['dateEcheance'] as String?;
    return Echeance(
      id: m['id'] as String,
      vehiculeId: m['vehiculeId'] as String,
      typeEcheanceId: m['typeEcheanceId'] as String,
      dateEcheance: date == null ? null : DateTime.parse(date),
      kmEcheance: m['kmEcheance'] as int?,
      intervalleMois: m['intervalleMois'] as int?,
      intervalleKm: m['intervalleKm'] as int?,
      delaisRappel:
          (jsonDecode(m['delaisRappel'] as String) as List).cast<int>(),
      statut: StatutEcheance.depuisCode(m['statut'] as String),
      note: m['note'] as String?,
      googleEventId: m['googleEventId'] as String?,
    );
  }
}
