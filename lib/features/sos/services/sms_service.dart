
import 'dart:io';

import 'package:flutter/services.dart';

class SmsService {
  static const MethodChannel _channel =
  MethodChannel('carnet_voiture/sms');

  /// Demande l'autorisation Android d'envoyer des SMS.
  Future<bool> demanderPermission() async {
    if (!Platform.isAndroid) return false;

    try {
      final autorise =
      await _channel.invokeMethod<bool>('requestPermission');

      return autorise ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Envoie directement un SMS depuis la carte SIM.
  Future<SmsEnvoiResultat> envoyerSms({
    required String telephone,
    required String message,
  }) async {
    if (!Platform.isAndroid) {
      return const SmsEnvoiResultat(
        succes: false,
        message: 'L’envoi SMS est disponible uniquement sur Android.',
      );
    }

    if (telephone.trim().isEmpty || message.trim().isEmpty) {
      return const SmsEnvoiResultat(
        succes: false,
        message: 'Le numéro ou le message est vide.',
      );
    }

    try {
      // Vérification de la permission SMS.
      final autorise = await demanderPermission();

      if (!autorise) {
        return const SmsEnvoiResultat(
          succes: false,
          message: 'Permission SMS refusée.',
        );
      }

      // Demande d'envoi à Android.
      final envoye = await _channel.invokeMethod<bool>('sendSms', {
        'phone': telephone.trim(),
        'message': message,
      });

      // Vérification de la réponse Android.
      if (envoye != true) {
        return const SmsEnvoiResultat(
          succes: false,
          message: 'Android n’a pas confirmé la demande d’envoi.',
        );
      }

      return const SmsEnvoiResultat(
        succes: true,
        message: 'Demande d’envoi SMS transmise à Android.',
      );
    } on PlatformException catch (e) {
      return SmsEnvoiResultat(
        succes: false,
        message: 'Échec de l’envoi SMS : ${e.message ?? e.code}',
      );
    } on MissingPluginException {
      return const SmsEnvoiResultat(
        succes: false,
        message: 'Service SMS Android indisponible.',
      );
    } catch (e) {
      return SmsEnvoiResultat(
        succes: false,
        message: 'Erreur inattendue : $e',
      );
    }
  }
}

class SmsEnvoiResultat {
  final bool succes;
  final String message;

  const SmsEnvoiResultat({
    required this.succes,
    required this.message,
  });
}
