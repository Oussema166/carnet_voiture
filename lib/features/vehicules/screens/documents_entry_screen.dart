import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../data/vehicule_repository.dart';
import '../models/vehicule.dart';
import 'document_gallery_screen.dart';
import 'vehicle_form_screen.dart';

class DocumentsEntryScreen extends StatefulWidget {
  const DocumentsEntryScreen({super.key});

  @override
  State<DocumentsEntryScreen> createState() => _DocumentsEntryScreenState();
}

class _DocumentsEntryScreenState extends State<DocumentsEntryScreen> {
  final _vehicles = VehiculeRepository();
  late Future<Vehicule?> _activeVehicle;

  @override
  void initState() {
    super.initState();
    _activeVehicle = _loadVehicle();
  }

  Future<Vehicule?> _loadVehicle() async {
    final active = await _vehicles.vehiculeActif();
    if (active != null && !active.archive) return active;
    final vehicles = await _vehicles.vehicules(inclureArchives: true);
    final available = vehicles.where((vehicle) => !vehicle.archive);
    if (available.isNotEmpty) return available.first;
    return vehicles.isEmpty ? null : vehicles.first;
  }

  Future<void> _reload() async {
    setState(() => _activeVehicle = _loadVehicle());
    await _activeVehicle;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return FutureBuilder<Vehicule?>(
      future: _activeVehicle,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.t('documents'))),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.t('load_error')),
                  TextButton(
                    onPressed: _reload,
                    child: Text(strings.t('retry')),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.t('documents'))),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final vehicle = snapshot.data;
        if (vehicle != null) {
          return DocumentGalleryScreen(vehicleId: vehicle.id);
        }
        return Scaffold(
          appBar: AppBar(title: Text(strings.t('documents'))),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.directions_car_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.t('no_active_vehicle_for_docs'),
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.t('document_scan_hint'),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const VehicleFormScreen(),
                        ),
                      );
                      if (mounted) await _reload();
                    },
                    icon: const Icon(Icons.add),
                    label: Text(strings.t('add_first_vehicle')),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
