
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/alerte_sos_repository.dart';
import '../models/alerte_sos.dart';

class HistoriqueSosScreen extends StatefulWidget {
  const HistoriqueSosScreen({
    super.key,
    this.repository,
  });

  final AlerteSosRepository? repository;

  @override
  State<HistoriqueSosScreen> createState() =>
      _HistoriqueSosScreenState();
}

class _HistoriqueSosScreenState extends State<HistoriqueSosScreen> {
  late final AlerteSosRepository _repository;

  List<AlerteSos> _alertes = [];
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AlerteSosRepository();
    _chargerHistorique();
  }

  Future<void> _chargerHistorique() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final alertes = await _repository.obtenirHistorique();

      if (!mounted) return;

      setState(() {
        _alertes = alertes;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erreur = 'Impossible de charger l’historique.';
        _chargement = false;
      });
    }
  }

  String _formaterDate(DateTime date) {
    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');
    final annee = date.year.toString();
    final heure = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$jour/$mois/$annee à $heure:$minute';
  }

  Future<void> _ouvrirGoogleMaps(AlerteSos alerte) async {
    if (!alerte.aPositionGps) return;

    final uri = Uri.parse(alerte.lienGoogleMaps!);

    try {
      final ouvert = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!ouvert && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d’ouvrir Google Maps.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de l’ouverture de la carte.'),
        ),
      );
    }
  }

  Future<void> _annulerAlerte(AlerteSos alerte) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annuler cette alerte ?'),
        content: const Text(
          'Voulez-vous vraiment marquer cette alerte comme annulée ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (confirmation != true) return;

    try {
      await _repository.annulerAlerte(alerte.id);

      if (!mounted) return;

      await _chargerHistorique();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alerte marquée comme annulée.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de l’annulation.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _construireCarte(AlerteSos alerte) {
    final annulee = alerte.estAnnulee;

    final couleur = annulee ? Colors.grey : Colors.red;
    final icone = alerte.declencheur == 'choc'
        ? Icons.car_crash
        : Icons.touch_app;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: couleur.withValues(alpha: 0.12),
                  child: Icon(icone, color: couleur),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alerte.declencheur == 'choc'
                            ? 'Détection de choc'
                            : 'Déclenchement manuel',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formaterDate(alerte.dateHeure),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: annulee
                        ? Colors.grey.withValues(alpha: 0.15)
                        : Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    annulee ? 'Annulée' : 'Enregistrée',
                    style: TextStyle(
                      color: annulee
                          ? Colors.grey
                          : Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Position GPS avec accès à Google Maps.
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: alerte.aPositionGps
                      ? InkWell(
                    onTap: () => _ouvrirGoogleMaps(alerte),
                    child: Text(
                      'Voir la position dans Google Maps',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                      : const Text(
                    'Position GPS non disponible',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Contacts associés à l'alerte.
            Row(
              children: [
                const Icon(Icons.people_outline, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${alerte.contactsPrevenus.length} contact(s) associé(s)',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),

            if (!annulee) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _annulerAlerte(alerte),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Marquer comme annulée'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique SOS'),
        actions: [
          IconButton(
            onPressed: _chargerHistorique,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _chargerHistorique,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      )
          : _alertes.isEmpty
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history,
              size: 65,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            const Text(
              'Aucune alerte SOS enregistrée.',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _chargerHistorique,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${_alertes.length} alerte(s) enregistrée(s)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            ..._alertes.map(_construireCarte),
          ],
        ),
      ),
    );
  }
}
