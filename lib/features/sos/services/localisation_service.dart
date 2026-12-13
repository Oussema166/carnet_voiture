
import 'package:geolocator/geolocator.dart';

class LocalisationService {
  /// Vérifie que la localisation est activée et demande les permissions.
  Future<bool> verifierPermissions() async {
    final serviceActive = await Geolocator.isLocationServiceEnabled();

    if (!serviceActive) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Récupère la position GPS actuelle.
  Future<Position?> obtenirPosition() async {
    try {
      final autorise = await verifierPermissions();

      if (!autorise) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      return null;
    }
  }
}
