import '../models/releve_kilometrique.dart';

class MileagePace {
  const MileagePace({required this.kmPerDay, required this.windowDays});
  final double kmPerDay;
  final int windowDays;
}

/// Average pace over the last 90 days, based on readings in that window.
class MileageLogic {
  static int? parseMileage(String? value) {
    if (value == null) return null;
    final normalizedDigits = String.fromCharCodes(
      value.runes.map((rune) {
        if (rune >= 0x0660 && rune <= 0x0669) return rune - 0x0660 + 0x30;
        if (rune >= 0x06F0 && rune <= 0x06F9) return rune - 0x06F0 + 0x30;
        return rune;
      }),
    );
    final compact = normalizedDigits.replaceAll(RegExp(r'\s'), '');
    if (!RegExp(r'^\d+$').hasMatch(compact)) return null;
    return int.tryParse(compact);
  }

  static double paceKmPerDay(
    List<ReleveKilometrique> readings, {
    DateTime? now,
  }) {
    if (readings.isEmpty) return 0;
    final aujourdhui = now ?? DateTime.now();
    final sorted = [...readings]..sort((a, b) => a.date.compareTo(b.date));
    final recent = sorted.where(
      (r) =>
          (r.date.isAfter(aujourdhui.subtract(const Duration(days: 90))) ||
              r.date.isAtSameMomentAs(
                aujourdhui.subtract(const Duration(days: 90)),
              )) &&
          !r.date.isAfter(aujourdhui),
    );
    var usable = recent.toList();
    if (usable.length < 2) {
      final latest = usable.isEmpty ? null : usable.last;
      if (latest == null) return 0;
      final prior = sorted.where((r) => r.date.isBefore(latest.date)).toList();
      if (prior.isEmpty) return 0;
      usable = [prior.last, latest];
    }
    final first = usable.first;
    final last = usable.last;
    final days = last.date.difference(first.date).inMinutes / 1440;
    if (days <= 0) return 0;
    final difference = last.kilometrage - first.kilometrage;
    return difference >= 0 ? difference / days : 0;
  }

  static MileagePace pace90Days(
    List<ReleveKilometrique> readings, {
    DateTime? now,
  }) =>
      MileagePace(kmPerDay: paceKmPerDay(readings, now: now), windowDays: 90);

  /// Estimates the date when [targetKm] is reached at [kmPerDay].
  static DateTime? estimateThresholdDate({
    required int currentKm,
    required int targetKm,
    required double kmPerDay,
    DateTime? now,
  }) {
    if (targetKm <= currentKm || kmPerDay <= 0) return null;
    final remaining = targetKm - currentKm;
    final days = (remaining / kmPerDay).ceil();
    return (now ?? DateTime.now()).add(Duration(days: days));
  }

  static DateTime? estimateDeadlineDate({
    required int kilometrageActuel,
    required int kmThreshold,
    required double kmPerDay,
    DateTime? now,
  }) =>
      estimateThresholdDate(
        currentKm: kilometrageActuel,
        targetKm: kmThreshold,
        kmPerDay: kmPerDay,
        now: now,
      );

  static bool validateLowerMileage({
    required int previousKm,
    required int newKm,
  }) =>
      newKm >= previousKm;
}
