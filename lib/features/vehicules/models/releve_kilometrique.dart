import '../logic/enums.dart';

class ReleveKilometrique {
  const ReleveKilometrique({
    required this.id,
    required this.vehiculeId,
    required this.date,
    required this.kilometrage,
    required this.source,
  });

  final String id;
  final String vehiculeId;
  final DateTime date;
  final int kilometrage;
  final MileageSource source;

  factory ReleveKilometrique.fromMap(Map<String, Object?> m) =>
      ReleveKilometrique(
        id: m['id'] as String,
        vehiculeId: m['vehiculeId'] as String,
        date: DateTime.parse(m['date'] as String),
        kilometrage: m['kilometrage'] as int,
        source: MileageSourceX.fromStorage(m['source'] as String? ?? 'manuel'),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'vehiculeId': vehiculeId,
        'date': date.toIso8601String(),
        'kilometrage': kilometrage,
        'source': source.storage,
      };
}
