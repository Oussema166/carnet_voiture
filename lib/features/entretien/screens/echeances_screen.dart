import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/entretien_repository.dart';
import '../logic/dates.dart';
import '../logic/echeance_logic.dart';
import '../models/echeance.dart';
import '../models/intervention.dart';
import '../models/type_echeance.dart';
import '../widgets/statut_badge.dart';
import 'cloture_screen.dart';
import 'echeance_form_screen.dart';
import 'interventions_screen.dart';

/// Écran principal du module Entretien : liste des échéances par statut,
/// filtrable par véhicule.
class EcheancesScreen extends StatefulWidget {
  const EcheancesScreen({super.key, this.repository});

  /// Injectable pour les tests ; par défaut, la vraie base.
  final EntretienRepository? repository;

  @override
  State<EcheancesScreen> createState() => _EcheancesScreenState();
}

class _EcheancesScreenState extends State<EcheancesScreen> {
  late final EntretienRepository _repo =
      widget.repository ?? EntretienRepository();

  List<VehiculeResume> _vehicules = [];
  Map<String, TypeEcheance> _types = {};
  List<Echeance> _echeances = [];

  /// `null` = tous les véhicules.
  String? _vehiculeId;

  /// `null` = tous les statuts.
  StatutEcheance? _filtre;

  bool _chargement = true;
  Object? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final vehicules = await _repo.vehicules();
      final types = await _repo.typesEcheance();
      if (_vehiculeId != null && !vehicules.any((v) => v.id == _vehiculeId)) {
        _vehiculeId = null;
      }
      final echeances = await _repo.echeances(
        vehiculeId: _vehiculeId,
        statut: _filtre,
      );
      if (!mounted) return;
      setState(() {
        _vehicules = vehicules;
        _types = {for (final t in types) t.id: t};
        _echeances = echeances;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e;
        _chargement = false;
      });
    }
  }

  VehiculeResume? _vehicule(String id) =>
      _vehicules.where((v) => v.id == id).firstOrNull;

  void _message(String texte) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texte)));

  // --- Actions ---------------------------------------------------------------

  Future<void> _ouvrirFormulaire({Echeance? echeance}) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EcheanceFormScreen(
          repository: _repo,
          vehicules: _vehicules,
          types: _types.values.toList(),
          vehiculeId: _vehiculeId ?? _vehicules.first.id,
          echeance: echeance,
        ),
      ),
    );
    if (ok == true) {
      _message(echeance == null ? 'Échéance ajoutée' : 'Échéance modifiée');
      _charger();
    }
  }

  Future<void> _cloturer(Echeance e) async {
    final resultat = await Navigator.push<ResultatCloture>(
      context,
      MaterialPageRoute(
        builder: (_) => ClotureScreen(
          repository: _repo,
          echeance: e,
          typeLibelle: _types[e.typeEcheanceId]?.libelle ?? 'Échéance',
          kmActuel: _vehicule(e.vehiculeId)?.kilometrageActuel,
        ),
      ),
    );
    if (resultat == null) return;
    final s = resultat.suivante;
    final date = s?.dateEcheance;
    _message(
      s == null
          ? 'Échéance marquée comme faite'
          : 'Faite ! Prochaine échéance ${date != null ? 'le ${formatDate(date)}' : 'à ${formatKm(s.kmEcheance!)}'}',
    );
    _charger();
  }

  Future<void> _supprimer(Echeance e) async {
    final libelle = _types[e.typeEcheanceId]?.libelle ?? 'cette échéance';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'échéance ?'),
        content: Text(
          '« $libelle » sera supprimée. '
          'L\'historique des interventions est conservé.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _repo.supprimer(e.id);
    _message('Échéance supprimée');
    _charger();
  }

  void _actions(Echeance e) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (e.statut != StatutEcheance.faite)
              ListTile(
                leading: const Icon(Icons.task_alt),
                title: const Text('Marquer comme faite'),
                onTap: () {
                  Navigator.pop(context);
                  _cloturer(e);
                },
              ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Modifier'),
              onTap: () {
                Navigator.pop(context);
                _ouvrirFormulaire(echeance: e);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Supprimer'),
              onTap: () {
                Navigator.pop(context);
                _supprimer(e);
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- Affichage -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entretien'),
        actions: [
          IconButton(
            tooltip: 'Historique des interventions',
            icon: const Icon(Icons.history),
            onPressed: _vehicules.isEmpty
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InterventionsScreen(
                        repository: _repo,
                        vehiculeId: _vehiculeId,
                      ),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: _vehicules.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _ouvrirFormulaire(),
              icon: const Icon(Icons.add),
              label: const Text('Échéance'),
            ),
      body: _corps(),
    );
  }

  Widget _corps() {
    if (_chargement && _vehicules.isEmpty && _erreur == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(child: Text('Erreur : $_erreur'));
    }
    if (_vehicules.isEmpty) {
      return _AucunVehicule(
        onDemo: () async {
          await _repo.creerVehiculeDeDemo();
          _charger();
        },
      );
    }

    return Column(
      children: [
        if (_vehicules.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DropdownButtonFormField<String?>(
              value: _vehiculeId,
              decoration: const InputDecoration(
                labelText: 'Véhicule',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Tous les véhicules'),
                ),
                for (final v in _vehicules)
                  DropdownMenuItem(value: v.id, child: Text(v.nom)),
              ],
              onChanged: (v) {
                _vehiculeId = v;
                _charger();
              },
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              _chip(null, 'Toutes'),
              for (final s in StatutEcheance.values) _chip(s, s.libelle),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _charger,
            child: _echeances.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          _filtre == null
                              ? 'Aucune échéance.\nAppuyez sur « + Échéance » pour en ajouter une.'
                              : 'Aucune échéance « ${_filtre!.libelle} ».',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: _echeances.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) => _tuile(_echeances[i]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _chip(StatutEcheance? statut, String texte) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(texte),
        selected: _filtre == statut,
        onSelected: (_) {
          _filtre = statut;
          _charger();
        },
      ),
    );
  }

  Widget _tuile(Echeance e) {
    final type = _types[e.typeEcheanceId];
    final vehicule = _vehicule(e.vehiculeId);
    final lignes = [
      ...decrireEcheance(
        e,
        kmActuel: vehicule?.kilometrageActuel,
        aujourdhui: DateTime.now(),
      ),
      if (_vehiculeId == null && _vehicules.length > 1 && vehicule != null)
        vehicule.nom,
    ];
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: StatutBadge.couleur(e.statut).withOpacity(0.12),
        foregroundColor: StatutBadge.couleur(e.statut),
        child: Icon(
          type?.estAdministrative ?? false
              ? Icons.description_outlined
              : Icons.build_outlined,
        ),
      ),
      title: Text(type?.libelle ?? 'Échéance'),
      subtitle: Text(lignes.join('\n')),
      isThreeLine: lignes.length > 1,
      trailing: StatutBadge(e.statut),
      onTap: () => _actions(e),
    );
  }
}

class _AucunVehicule extends StatelessWidget {
  const _AucunVehicule({required this.onDemo});

  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_car_outlined, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Aucun véhicule.\nAjoutez d\'abord un véhicule dans le module Véhicules.',
              textAlign: TextAlign.center,
            ),
            // Bouton visible seulement en mode debug, en attendant le module
            // de Maram. À supprimer à l'intégration.
            if (kDebugMode) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: onDemo,
                icon: const Icon(Icons.bug_report_outlined),
                label: const Text('Créer un véhicule de démo (debug)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
