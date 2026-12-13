
import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

/// Détecte les accélérations importantes du téléphone.
///
/// Le seuil est configurable pour permettre les tests
/// et les ajustements ultérieurs.
class DetecteurChoc {
  DetecteurChoc({
    required this.onChoc,
    this.seuilAcceleration = 25.0,
    this.delaiEntreAlertes = const Duration(seconds: 10),
    Stream<AccelerometerEvent> Function()? fluxAccelerometre,
    DateTime Function()? maintenant,
  })  : _fluxAccelerometre =
      fluxAccelerometre ?? accelerometerEventStream,
        _maintenant = maintenant ?? DateTime.now;

  /// Fonction appelée lorsqu'un choc potentiel est détecté.
  final void Function() onChoc;

  /// Seuil d'accélération en m/s².
  /// Valeur initiale : 25 m/s².
  final double seuilAcceleration;

  /// Temps minimum entre deux détections.
  final Duration delaiEntreAlertes;

  final Stream<AccelerometerEvent> Function() _fluxAccelerometre;
  final DateTime Function() _maintenant;

  StreamSubscription<AccelerometerEvent>? _subscription;

  DateTime? _derniereDetection;

  bool get estActif => _subscription != null;

  /// Démarre l'écoute de l'accéléromètre.
  void demarrer() {
    if (estActif) return;

    _subscription = _fluxAccelerometre().listen(
      _analyserEvenement,
    );
  }

  /// Analyse les données reçues de l'accéléromètre.
  void _analyserEvenement(AccelerometerEvent evenement) {
    final acceleration = sqrt(
      evenement.x * evenement.x +
          evenement.y * evenement.y +
          evenement.z * evenement.z,
    );

    if (acceleration < seuilAcceleration) return;

    final maintenant = _maintenant();

    // Évite les déclenchements répétés.
    if (_derniereDetection != null) {
      final tempsEcoule =
      maintenant.difference(_derniereDetection!);

      if (tempsEcoule < delaiEntreAlertes) return;
    }

    _derniereDetection = maintenant;

    onChoc();
  }

  /// Arrête l'écoute de l'accéléromètre.
  Future<void> arreter() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  /// Libère les ressources.
  Future<void> dispose() async {
    await arreter();
  }
}
