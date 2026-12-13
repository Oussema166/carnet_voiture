import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/localization/app_strings.dart';
import '../../entretien/data/entretien_repository.dart';
import '../../entretien/models/echeance.dart';
import '../../entretien/models/type_echeance.dart';
import '../data/releve_repository.dart';
import '../data/vehicule_repository.dart';
import '../logic/mileage_logic.dart';
import '../models/vehicule.dart';
import 'vehicle_form_screen.dart';
import 'mileage_screen.dart';
import 'document_gallery_screen.dart';

class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  final _vehicles = VehiculeRepository();
  final _readings = ReleveRepository();
  final _maintenance = EntretienRepository();
  final _targetKmController = TextEditingController();
  Vehicule? _vehicle;
  List<Echeance> _kilometerDeadlines = [];
  Map<String, TypeEcheance> _deadlineTypes = {};
  double _pace = 0;
  bool _loading = true;
  bool _loadFailed = false;
  DateTime? _estimatedDate;
  int? _estimatedTarget;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _targetKmController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final vehicle = await _vehicles.vehicule(widget.vehicleId);
      var deadlines = <Echeance>[];
      var types = <String, TypeEcheance>{};
      if (vehicle != null) {
        final readings = await _readings.historique(vehicle.id);
        _pace = MileageLogic.paceKmPerDay(readings);
        deadlines = await _maintenance.echeances(vehiculeId: vehicle.id);
        types = {
          for (final type in await _maintenance.typesEcheance()) type.id: type,
        };
      }
      if (!mounted) return;
      setState(() {
        _vehicle = vehicle;
        _kilometerDeadlines = deadlines;
        _deadlineTypes = types;
        _loading = false;
      });
    } on DatabaseException {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _estimateDeadline() async {
    final strings = AppStrings.of(context);
    final vehicle = _vehicle;
    if (vehicle == null) return;
    _targetKmController.text = (vehicle.kilometrageActuel + 10000).toString();
    final targetValue = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('choose_target')),
        content: TextField(
          controller: _targetKmController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: strings.t('mileage')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, _targetKmController.text.trim()),
            child: Text(strings.t('estimate_date')),
          ),
        ],
      ),
    );
    if (!mounted || targetValue == null) return;
    final target = MileageLogic.parseMileage(targetValue);
    if (target == null || target <= vehicle.kilometrageActuel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.t('target_must_exceed_current'))),
      );
      return;
    }
    final estimate = MileageLogic.estimateThresholdDate(
      currentKm: vehicle.kilometrageActuel,
      targetKm: target,
      kmPerDay: _pace,
    );
    if (estimate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.t('insufficient_history'))),
      );
      return;
    }
    setState(() {
      _estimatedDate = estimate;
      _estimatedTarget = target;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final vehicle = _vehicle;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loadFailed) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.t('load_error')),
              TextButton(
                onPressed: _load,
                child: Text(strings.t('retry')),
              ),
            ],
          ),
        ),
      );
    }
    if (vehicle == null) {
      return Scaffold(
        body: Center(child: Text(strings.t('vehicle_not_found'))),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(vehicle.nom),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: strings.t('edit'),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VehicleFormScreen(vehicle: vehicle),
                ),
              );
              await _load();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.speed),
              title: Text(strings.t('mileage')),
              subtitle: Text(
                '${vehicle.kilometrageActuel} km · ~${_pace.toStringAsFixed(1)} km/j',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MileageScreen(vehicleId: vehicle.id),
                  ),
                );
                await _load();
              },
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t('target_mileage'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '~${_pace.toStringAsFixed(1)} ${strings.t('km_per_day')} · ${strings.t('pace_90_days')}',
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (_estimatedDate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${strings.t('estimate_date')} ${_estimatedTarget ?? ''} km: ${_estimatedDate!.day.toString().padLeft(2, '0')}/${_estimatedDate!.month.toString().padLeft(2, '0')}/${_estimatedDate!.year}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _estimateDeadline,
                    icon: const Icon(Icons.event_available_outlined),
                    label: Text(strings.t('choose_target')),
                  ),
                  if (_pace <= 0)
                    Text(
                      strings.t('insufficient_history'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t('mileage_deadlines'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ..._kilometerDeadlines
                      .where(
                    (deadline) =>
                        deadline.kmEcheance != null &&
                        deadline.statut != StatutEcheance.faite,
                  )
                      .map((deadline) {
                    final target = deadline.kmEcheance!;
                    final estimate = MileageLogic.estimateThresholdDate(
                      currentKm: vehicle.kilometrageActuel,
                      targetKm: target,
                      kmPerDay: _pace,
                    );
                    final type = _deadlineTypes[deadline.typeEcheanceId];
                    final translatedLabel = type == null
                        ? null
                        : strings.t(
                            'maintenance_type_${type.code.toLowerCase()}',
                          );
                    final label = translatedLabel == null ||
                            translatedLabel.startsWith('maintenance_type_')
                        ? type?.libelle ?? strings.t('maintenance_deadline')
                        : translatedLabel;
                    final detail = target <= vehicle.kilometrageActuel
                        ? '${strings.t('threshold_reached')} · $target km'
                        : estimate == null
                            ? '$target km · ${strings.t('insufficient_history')}'
                            : '$target km · ${strings.t('estimated_on')} ${_formatDate(estimate)}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        target <= vehicle.kilometrageActuel
                            ? Icons.warning_amber_outlined
                            : Icons.event_available_outlined,
                      ),
                      title: Text(label),
                      subtitle: Text(
                        detail,
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    );
                  }),
                  if (_kilometerDeadlines.every(
                    (deadline) =>
                        deadline.kmEcheance == null ||
                        deadline.statut == StatutEcheance.faite,
                  ))
                    Text(strings.t('no_mileage_deadlines')),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(strings.t('documents')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DocumentGalleryScreen(vehicleId: vehicle.id),
                ),
              ),
            ),
          ),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: Text(strings.t('active_vehicle')),
                  trailing: vehicle.archive
                      ? Chip(label: Text(strings.t('archived')))
                      : FilledButton(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await _vehicles.setVehiculeActif(vehicle.id);
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(strings.t('active_set')),
                                ),
                              );
                            }
                          },
                          child: Text(strings.t('activate')),
                        ),
                ),
              ],
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: Text(
                vehicle.archive
                    ? AppStrings.of(context).t('restore_vehicle')
                    : AppStrings.of(context).t('archive'),
              ),
              trailing: Switch(
                value: vehicle.archive,
                onChanged: (value) async {
                  await _vehicles.archiver(vehicle.id, archive: value);
                  await _load();
                },
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(AppStrings.of(context).t('delete')),
              onTap: () async {
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                final deleteStrings = AppStrings.of(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(deleteStrings.t('delete_vehicle')),
                    content: Text(
                      deleteStrings.t('delete_vehicle_warning'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(deleteStrings.t('cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(deleteStrings.t('delete')),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  try {
                    await _vehicles.supprimer(vehicle.id);
                    if (mounted) navigator.pop();
                  } on DatabaseException {
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(strings.t('save_error'))),
                      );
                    }
                  } on StateError {
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(strings.t('vehicle_not_found'))),
                      );
                    }
                  } on FileSystemException {
                    if (mounted) {
                      navigator.pop();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            strings.t('vehicle_files_cleanup_warning'),
                          ),
                        ),
                      );
                    }
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
