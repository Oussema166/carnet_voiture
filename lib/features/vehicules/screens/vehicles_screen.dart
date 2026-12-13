import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../data/releve_repository.dart';
import '../data/vehicule_repository.dart';
import '../logic/mileage_logic.dart';
import '../models/vehicule.dart';
import '../widgets/active_vehicle_card.dart';
import 'vehicle_form_screen.dart';
import 'vehicle_detail_screen.dart';
import 'settings_screen.dart';
import 'mileage_screen.dart';
import 'document_gallery_screen.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});
  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final _vehicles = VehiculeRepository();
  final _readings = ReleveRepository();
  late Future<List<Vehicule>> _future;
  Vehicule? _active;
  double _pace = 0;
  bool _includeArchived = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final future = _vehicles.vehicules(inclureArchives: _includeArchived);
    setState(() => _future = future);
    final active = await _vehicles.vehiculeActif();
    if (active != null && !active.archive) {
      final readings = await _readings.historique(active.id);
      _pace = MileageLogic.paceKmPerDay(readings);
    }
    if (mounted) setState(() => _active = active);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('vehicles')),
        actions: [
          IconButton(
            tooltip: strings.t('settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const VehicleFormScreen()),
          );
          await _reload();
        },
        icon: const Icon(Icons.add),
        label: Text(strings.t('add_vehicle')),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<Vehicule>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(strings.t('load_error')),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: Text(strings.t('retry')),
                      ),
                    ],
                  ),
                ),
              );
            }
            final vehicles = snapshot.data ?? [];
            if (vehicles.isEmpty) {
              return ListView(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 16,
                        top: 12,
                      ),
                      child: FilterChip(
                        label: Text(strings.t('archived')),
                        selected: _includeArchived,
                        onSelected: (value) {
                          setState(() {
                            _includeArchived = value;
                            _future = _vehicles.vehicules(
                              inclureArchives: value,
                            );
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 120),
                  const Icon(Icons.directions_car_outlined, size: 72),
                  const SizedBox(height: 16),
                  Center(child: Text(strings.t('empty_vehicles'))),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      strings.t('empty_vehicle_hint'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Center(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const VehicleFormScreen(),
                          ),
                        );
                        await _reload();
                      },
                      icon: const Icon(Icons.add),
                      label: Text(strings.t('add_first_vehicle')),
                    ),
                  ),
                ],
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_active != null && !_active!.archive)
                  ActiveVehicleCard(
                    vehicle: _active!,
                    paceKmPerDay: _pace,
                    onMileageTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MileageScreen(vehicleId: _active!.id),
                      ),
                    ),
                    onDocumentsTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DocumentGalleryScreen(
                          vehicleId: _active!.id,
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilterChip(
                    label: Text(strings.t('archived')),
                    selected: _includeArchived,
                    onSelected: (value) {
                      setState(() {
                        _includeArchived = value;
                        _future = _vehicles.vehicules(
                          inclureArchives: value,
                        );
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                for (final vehicle in vehicles)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 72,
                          height: 72,
                          child: vehicle.photoChemin != null &&
                                  File(vehicle.photoChemin!).existsSync()
                              ? Image.file(
                                  File(vehicle.photoChemin!),
                                  fit: BoxFit.cover,
                                )
                              : ColoredBox(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  child: Icon(
                                    Icons.directions_car_outlined,
                                    size: 34,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                        ),
                      ),
                      title: Text(vehicle.nom),
                      subtitle: Text(
                        '${vehicle.marque ?? ''} ${vehicle.modele ?? ''}\n'
                        '${vehicle.immatriculation}'
                        '${vehicle.annee == null ? '' : ' · ${vehicle.annee}'}'
                        '\n${vehicle.kilometrageActuel} km',
                      ),
                      isThreeLine: true,
                      trailing: vehicle.archive
                          ? Chip(label: Text(strings.t('archived')))
                          : vehicle.id == _active?.id
                              ? Chip(label: Text(strings.t('active')))
                              : IconButton(
                                  tooltip: strings.t('switch_active'),
                                  icon:
                                      const Icon(Icons.radio_button_unchecked),
                                  onPressed: () async {
                                    await _vehicles
                                        .setVehiculeActif(vehicle.id);
                                    await _reload();
                                  },
                                ),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                VehicleDetailScreen(vehicleId: vehicle.id),
                          ),
                        );
                        await _reload();
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
