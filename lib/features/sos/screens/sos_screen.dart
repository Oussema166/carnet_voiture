
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'contacts_urgence_screen.dart';
import 'historique_sos_screen.dart';
import 'recherche_proximite_screen.dart';

import '../data/alerte_sos_repository.dart';
import '../data/sos_repository.dart';
import '../services/detecteur_choc.dart';
import '../services/localisation_service.dart';
import '../services/sms_service.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({
    super.key,
    this.repository,
    this.contactsRepository,
    this.smsService,
    this.fluxAccelerometre,
  });

  final AlerteSosRepository? repository;
  final SosRepository? contactsRepository;
  final SmsService? smsService;
  final Stream<AccelerometerEvent> Function()? fluxAccelerometre;

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  late final AlerteSosRepository _repository =
      widget.repository ?? AlerteSosRepository();

  late final SosRepository _contactsRepository =
      widget.contactsRepository ?? SosRepository();

  late final SmsService _smsService =
      widget.smsService ?? SmsService();

  final LocalisationService _localisationService =
  LocalisationService();

  DetecteurChoc? _detecteur;

  bool _chargement = false;
  bool _chocEnCours = false;

  int _secondesRestantes = 30;

  Timer? _timerCompteARebours;

  @override
  void initState() {
    super.initState();

    final flux = widget.fluxAccelerometre;

    if (flux != null) {
      _initialiserDetecteur(flux);
    } else if (Platform.isAndroid || Platform.isIOS) {
      _initialiserDetecteur();
    }
  }

  void _initialiserDetecteur([
    Stream<AccelerometerEvent> Function()? flux,
  ]) {
    _detecteur = DetecteurChoc(
      onChoc: _gererChocDetecte,
      fluxAccelerometre: flux,
    );

    _detecteur!.demarrer();
  }

  @override
  void dispose() {
    _timerCompteARebours?.cancel();
    unawaited(_detecteur?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  void _gererChocDetecte() {
    if (!mounted || _chocEnCours || _chargement) return;

    setState(() {
      _chocEnCours = true;
      _secondesRestantes = 30;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Choc potentiel détecté ! Vérifiez votre situation.',
        ),
        duration: Duration(seconds: 3),
      ),
    );

    _timerCompteARebours = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_secondesRestantes <= 1) {
          timer.cancel();
          _timerCompteARebours = null;

          setState(() {
            _chocEnCours = false;
            _secondesRestantes = 0;
          });

          _enregistrerAlerte(declencheur: 'choc');
        } else {
          setState(() {
            _secondesRestantes--;
          });
        }
      },
    );
  }

  void _annulerCompteARebours() {
    _timerCompteARebours?.cancel();
    _timerCompteARebours = null;

    setState(() {
      _chocEnCours = false;
      _secondesRestantes = 30;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Alerte automatique annulée.'),
      ),
    );
  }

  Future<void> _enregistrerAlerte({
    required String declencheur,
  }) async {
    if (_chargement) return;

    setState(() => _chargement = true);

    try {
      // 1. Récupération de la position GPS.
      final position = (Platform.isAndroid || Platform.isIOS)
          ? await _localisationService.obtenirPosition().timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      )
          : null;

      // 2. Enregistrement local de l'alerte.
      final alerteId = await _repository.enregistrerAlerte(
        declencheur: declencheur,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );

      // 3. Envoi des SMS uniquement sur Android.
      int nombreSmsAcceptes = 0;
      int nombreContacts = 0;
      String? erreurSms;

      if (Platform.isAndroid) {
        try {
          final contacts =
          await _contactsRepository.obtenirContacts();

          // Contacts personnels prioritaires uniquement.
          final contactsPrioritaires = contacts
              .where(
                (contact) =>
            contact.estPrioritaire &&
                contact.type != 'officiel' &&
                contact.telephone.trim().isNotEmpty,
          )
              .toList();

          nombreContacts = contactsPrioritaires.length;

          if (contactsPrioritaires.isNotEmpty) {
            final lienPosition = position != null
                ? '\nMa position : '
                'https://www.google.com/maps/search/?api=1'
                '&query=${position.latitude},${position.longitude}'
                : '\nMa position GPS est indisponible.';

            final message = declencheur == 'choc'
                ? 'ALERTE SOS : un choc potentiel a été détecté. '
                'J’ai peut-être besoin d’aide.$lienPosition'
                : 'ALERTE SOS : j’ai déclenché une demande '
                'd’assistance. Merci de me contacter.$lienPosition';

            final idsPrevenus = <String>[];

            for (final contact in contactsPrioritaires) {
              final resultat = await _smsService.envoyerSms(
                telephone: contact.telephone,
                message: message,
              );

              if (resultat.succes) {
                idsPrevenus.add(contact.id);
                nombreSmsAcceptes++;
              }
            }

            // Mise à jour des contacts prévenus.
            if (idsPrevenus.isNotEmpty) {
              await _repository.mettreAJourContactsPrevenus(
                alerteId: alerteId,
                contactsPrevenus: idsPrevenus,
              );
            }
          }
        } catch (e) {
          erreurSms = e.toString();
        }
      }

      if (!mounted) return;

      final positionMessage = position != null
          ? 'Position GPS enregistrée.'
          : 'Position GPS indisponible.';

      String messageFinal;

      if (!Platform.isAndroid) {
        messageFinal = 'Alerte enregistrée. $positionMessage '
            'L’envoi SMS est disponible uniquement sur Android.';
      } else if (erreurSms != null) {
        messageFinal = 'Alerte enregistrée. $positionMessage '
            'Erreur pendant la préparation des SMS.';
      } else if (nombreContacts == 0) {
        messageFinal = 'Alerte enregistrée. $positionMessage '
            'Aucun contact personnel prioritaire à prévenir.';
      } else {
        messageFinal = 'Alerte enregistrée. $positionMessage '
            '$nombreSmsAcceptes/$nombreContacts demandes d’envoi SMS '
            'acceptées par Android.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messageFinal),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l’enregistrement : $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _chargement = false);
      }
    }
  }

  Future<void> _confirmerSos() async {
    if (_chargement || _chocEnCours) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer l’alerte SOS ?'),
        content: const Text(
          'Voulez-vous déclencher une alerte SOS ? '
              'La position GPS sera récupérée si elle est disponible. '
              'Sur Android, un SMS sera envoyé aux contacts personnels '
              'que vous avez définis comme prioritaires. '
              'Les services d’urgence officiels ne seront pas contactés '
              'automatiquement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (confirmation != true || !mounted) return;

    await _enregistrerAlerte(declencheur: 'manuel');
  }

  void _ouvrirContacts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ContactsUrgenceScreen(),
      ),
    );
  }

  void _ouvrirHistorique() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const HistoriqueSosScreen(),
      ),
    );
  }

  // Ouverture de la recherche de proximité.
  void _ouvrirRechercheProximite() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RechercheProximiteScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS et assistance'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                size: 72,
                color: Colors.red,
              ),

              const SizedBox(height: 16),

              const Text(
                'Besoin d’aide ?',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Maintenez le bouton SOS enfoncé pour préparer '
                    'une alerte.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 40),

              // Bouton SOS manuel.
              GestureDetector(
                onLongPress:
                (_chargement || _chocEnCours) ? null : _confirmerSos,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.30),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: _chargement
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.sos,
                          color: Colors.white,
                          size: 65,
                        ),
                        Text(
                          'SOS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Appui long pour déclencher',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),

              // Compte à rebours après un choc.
              if (_chocEnCours) ...[
                const SizedBox(height: 28),

                Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.red,
                          size: 45,
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Choc potentiel détecté !',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Une alerte SOS sera enregistrée '
                              'automatiquement dans :',
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 12),

                        Text(
                          '$_secondesRestantes secondes',
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _annulerCompteARebours,
                            icon: const Icon(Icons.close),
                            label: const Text(
                              'Je vais bien - Annuler',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Contacts d'urgence.
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _ouvrirContacts,
                  icon: const Icon(Icons.contacts_outlined),
                  label: const Text('Mes contacts d’urgence'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Historique SOS.
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _ouvrirHistorique,
                  icon: const Icon(Icons.history),
                  label: const Text('Historique SOS'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Recherche de garages, dépanneurs et hôpitaux.
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _ouvrirRechercheProximite,
                  icon: const Icon(Icons.travel_explore),
                  label: const Text(
                    'Garages, dépanneurs et hôpitaux à proximité',
                    textAlign: TextAlign.center,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.blue,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          'Les alertes sont enregistrées localement. '
                              'Sur Android, les SMS sont adressés aux '
                              'contacts personnels prioritaires uniquement. '
                              'Les numéros officiels ne sont jamais contactés '
                              'automatiquement. '
                              '${Platform.isAndroid || Platform.isIOS ? '' : 'La détection physique des chocs et l’envoi SMS nécessitent un appareil Android.'}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
