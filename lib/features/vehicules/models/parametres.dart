import '../logic/enums.dart';

class ParametresVehicule {
  const ParametresVehicule({
    this.langue = AppLanguage.fr,
    this.theme = AppTheme.system,
    this.heureNotifications = '09:00',
    this.verrouillagePin,
    this.vehiculeActifId,
    this.versionSchema = 1,
  });

  final AppLanguage langue;
  final AppTheme theme;
  final String heureNotifications;
  final String? verrouillagePin;
  final String? vehiculeActifId;
  final int versionSchema;

  factory ParametresVehicule.fromMap(Map<String, Object?> m) {
    final theme = (m['theme'] as String?) ?? 'system';
    return ParametresVehicule(
      langue:
          (m['langue'] as String?) == 'ar' ? AppLanguage.ar : AppLanguage.fr,
      theme: theme == 'dark' || theme == 'sombre'
          ? AppTheme.dark
          : theme == 'light' || theme == 'clair'
              ? AppTheme.light
              : AppTheme.system,
      heureNotifications: (m['heureNotifications'] as String?) ?? '09:00',
      verrouillagePin:
          (m['verrouillagePin'] as String?) ?? (m['codePin'] as String?),
      vehiculeActifId: m['vehiculeActifId'] as String?,
      versionSchema: (m['versionSchema'] as int?) ?? 1,
    );
  }

  Map<String, Object?> toMap() => {
        'id': 1,
        'langue': langue.name,
        'theme': switch (theme) {
          AppTheme.light => 'clair',
          AppTheme.dark => 'sombre',
          AppTheme.system => 'systeme',
        },
        'heureNotifications': heureNotifications,
        'codePin': verrouillagePin,
        'vehiculeActifId': vehiculeActifId,
        'versionSchema': versionSchema,
      };
}
