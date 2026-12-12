import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../models/vehicule.dart';

class ActiveVehicleCard extends StatelessWidget {
  const ActiveVehicleCard({
    super.key,
    required this.vehicle,
    required this.paceKmPerDay,
    required this.onMileageTap,
    required this.onDocumentsTap,
  });

  final Vehicule vehicle;
  final double paceKmPerDay;
  final VoidCallback onMileageTap;
  final VoidCallback onDocumentsTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final photo = vehicle.photoChemin;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: scheme.primaryContainer,
                  backgroundImage: photo != null && File(photo).existsSync()
                      ? FileImage(File(photo))
                      : null,
                  child: photo == null || !File(photo).existsSync()
                      ? Icon(Icons.directions_car,
                          size: 38, color: scheme.primary)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.t('active_vehicle'),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        vehicle.nom,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${vehicle.marque ?? ''} ${vehicle.modele ?? ''}'
                            .trim(),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(
                            label: Text(
                              vehicle.immatriculation,
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(
                              '${vehicle.kilometrageActuel} km',
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(
                              '~${paceKmPerDay.toStringAsFixed(1)} km/j',
                              style: const TextStyle(
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onMileageTap,
                  icon: const Icon(Icons.speed_outlined),
                  label: Text(strings.t('odometer_action')),
                ),
                OutlinedButton.icon(
                  onPressed: onDocumentsTap,
                  icon: const Icon(Icons.folder_open_outlined),
                  label: Text(strings.t('document_action')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
