import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/localization/app_strings.dart';
import '../data/releve_repository.dart';
import '../data/vehicule_repository.dart';
import '../logic/enums.dart';
import '../logic/mileage_logic.dart';
import '../models/releve_kilometrique.dart';
import '../services/ocr_service.dart';

class MileageScreen extends StatefulWidget {
  const MileageScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  State<MileageScreen> createState() => _MileageScreenState();
}

class _MileageScreenState extends State<MileageScreen> {
  final _readings = ReleveRepository();
  final _vehicles = VehiculeRepository();
  final _ocr = OcrService();
  final _controller = TextEditingController();
  List<ReleveKilometrique> _history = [];
  List<int> _candidates = [];
  String? _photo;
  bool _loading = false;
  double _pace = 0;
  String? _scanMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ocr.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final history = await _readings.historique(widget.vehicleId);
    if (!mounted) return;
    setState(() {
      _history = history;
      _pace = MileageLogic.paceKmPerDay(history);
    });
  }

  Future<void> _scan() async {
    final cameraStatus = await Permission.camera.request();
    if (!cameraStatus.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).t('camera_denied')),
          action: SnackBarAction(
            label: AppStrings.of(context).t('open_settings'),
            onPressed: openAppSettings,
          ),
        ),
      );
      return;
    }
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 100,
      );
      if (picked == null) return;
      setState(() {
        _photo = picked.path;
        _loading = true;
        _scanMessage = null;
        _candidates = [];
      });
      final candidates = await _ocr.odometerCandidates(picked.path);
      if (!mounted) return;
      setState(() {
        _candidates = candidates;
        if (candidates.isNotEmpty) {
          _controller.text = candidates.first.toString();
        } else {
          _scanMessage = AppStrings.of(context).t('no_ocr_candidates');
        }
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() => _scanMessage = AppStrings.of(context).t('scan_failed'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _confirmLowerMileage(int previous, int newKm) async {
    final strings = AppStrings.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(strings.t('lower_mileage_title')),
        content: Text(
          '${strings.t('lower_mileage_warning')} $previous -> $newKm',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.t('confirm')),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _save() async {
    final km = int.tryParse(_controller.text.trim());
    if (km == null || km < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).t('mileage_positive'))),
      );
      return;
    }
    final vehicle = await _vehicles.vehicule(widget.vehicleId);
    final previous = vehicle?.kilometrageActuel ?? 0;
    var confirmed = false;
    if (km < previous) {
      confirmed = await _confirmLowerMileage(previous, km);
      if (!confirmed) return;
    }
    await _readings.creer(
      vehiculeId: widget.vehicleId,
      kilometrage: km,
      source: _photo == null ? MileageSource.manuel : MileageSource.photo,
      confirmationKmInferieur: confirmed,
    );
    _controller.clear();
    _candidates = [];
    _photo = null;
    _scanMessage = null;
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).t('reading_saved'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.t('mileage'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.timeline),
              title: Text(
                '~${_pace.toStringAsFixed(1)} ${strings.t('km_per_day')}',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              subtitle: Text(strings.t('pace_90_days')),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.center_focus_strong_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.t('odometer_frame'),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(strings.t('capture_hint')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _scan,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(strings.t('camera_scan')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _photo = null),
                  icon: const Icon(Icons.keyboard),
                  label: Text(strings.t('manual_entry')),
                ),
              ),
            ],
          ),
          if (_photo != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(File(_photo!), fit: BoxFit.cover),
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 35,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.primary,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_loading) const LinearProgressIndicator(),
          if (_scanMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _scanMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: strings.t('mileage')),
          ),
          if (_candidates.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final candidate in _candidates)
                    ChoiceChip(
                      label: Text(candidate.toString()),
                      selected: _controller.text == candidate.toString(),
                      onSelected: (_) => setState(
                        () => _controller.text = candidate.toString(),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: Text(strings.t('save'))),
          const Divider(height: 32),
          for (final reading in _history.reversed)
            ListTile(
              leading: const Icon(Icons.speed_outlined),
              title: Text(
                '${reading.kilometrage} km',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              subtitle: Text(
                '${reading.date.day.toString().padLeft(2, '0')}/${reading.date.month.toString().padLeft(2, '0')}/${reading.date.year} · ${reading.source.name}',
              ),
            ),
        ],
      ),
    );
  }
}
