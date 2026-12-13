enum DocumentExpiryStatus { missing, valid, expiring, expired }

class DocumentExpiryLogic {
  static DocumentExpiryStatus status({
    required bool hasDocument,
    DateTime? expiration,
    DateTime? now,
  }) {
    if (!hasDocument) return DocumentExpiryStatus.missing;
    if (expiration == null) return DocumentExpiryStatus.valid;
    final today = (now ?? DateTime.now());
    final todayDate = DateTime(today.year, today.month, today.day);
    final expirationDate =
        DateTime(expiration.year, expiration.month, expiration.day);
    final days = expirationDate.difference(todayDate).inDays;
    if (days < 0) return DocumentExpiryStatus.expired;
    if (days <= 30) return DocumentExpiryStatus.expiring;
    return DocumentExpiryStatus.valid;
  }

  static List<int> reminderOffsets() => const [30, 7, 1, 0];

  static List<DateTime> scheduledReminders(
    DateTime expiration, {
    DateTime? now,
  }) {
    final today = (now ?? DateTime.now());
    final todayDate = DateTime(today.year, today.month, today.day);
    final base = DateTime(expiration.year, expiration.month, expiration.day);
    return reminderOffsets()
        .map((offset) => base.subtract(Duration(days: offset)))
        .where((date) => !date.isBefore(todayDate))
        .toList(growable: false);
  }
}
