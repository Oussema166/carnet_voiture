import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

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

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

DateTime _effectiveDate(DateTime date) {
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return now;
  }
  return date;
}

class _MileageScreenState extends State<MileageScreen> {
  final _readings = ReleveRepository();
  final _vehicles = VehiculeRepository();
  final _ocr = OcrService();
  final _controller = TextEditingController();
  List<ReleveKilometrique> _history = [];
  DateTime _readingDate = DateTime.now();
  List<int> _candidates = [];
  String? _photo;
  bool _loading = false;
  bool _saving = false;
  double _pace = 0;
  String? _scanMessage;
  String? _historyError;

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
    try {
      final history = await _readings.historique(widget.vehicleId);
      if (!mounted) return;
      setState(() {
        _history = history;
        _pace = MileageLogic.paceKmPerDay(history);
        _historyError = null;
      });
    } on DatabaseException {
      if (mounted) {
        setState(() => _historyError = AppStrings.of(context).t('load_error'));
      }
    }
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
    if (_saving) return;
    final km = MileageLogic.parseMileage(_controller.text);
    if (km == null || km < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).t('mileage_positive'))),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final vehicle = await _vehicles.vehicule(widget.vehicleId);
      if (vehicle == null) throw StateError('Véhicule introuvable.');
      final date = _effectiveDate(_readingDate);
      final latest = _history.isEmpty ? null : _history.last;
      var confirmed = false;
      if (km < vehicle.kilometrageActuel &&
          (latest == null || !date.isBefore(latest.date))) {
        confirmed = await _confirmLowerMileage(vehicle.kilometrageActuel, km);
        if (!confirmed || !mounted) return;
      }
      await _readings.creer(
        vehiculeId: widget.vehicleId,
        kilometrage: km,
        date: date,
        source: _photo == null ? MileageSource.manuel : MileageSource.photo,
        confirmationKmInferieur: confirmed,
      );
      if (!mounted) return;
      _controller.clear();
      _candidates = [];
      _photo = null;
      _scanMessage = null;
      _readingDate = DateTime.now();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).t('reading_saved'))),
        );
      }
    } on DatabaseException {
      if (mounted) _showSaveError();
    } on ArgumentError {
      if (mounted) _showSaveError();
    } on StateError {
      if (mounted) _showSaveError();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).t('save_error'))),
    );
  }

  Future<void> _editReading(ReleveKilometrique reading) async {
    final strings = AppStrings.of(context);
    final controller = TextEditingController(
      text: reading.kilometrage.toString(),
    );
    try {
      var date = reading.date;
      final result = await showDialog<({String mileage, DateTime date})>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(strings.t('edit')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: InputDecoration(labelText: strings.t('mileage')),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime(1950),
                      lastDate: now,
                      initialDate: date.isAfter(now) ? now : date,
                    );
                    if (picked != null) setDialogState(() => date = picked);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(_formatDate(date)),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(strings.t('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  context,
                  (mileage: controller.text, date: date),
                ),
                child: Text(strings.t('save')),
              ),
            ],
          ),
        ),
      );
      if (!mounted || result == null) return;
      final km = MileageLogic.parseMileage(result.mileage);
      if (km == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('mileage_positive'))),
        );
        return;
      }
      var confirmed = false;
      final corrected = ReleveKilometrique(
        id: reading.id,
        vehiculeId: reading.vehiculeId,
        date: _effectiveDate(result.date),
        kilometrage: km,
        source: reading.source,
      );
      try {
        await _readings.modifier(corrected);
      } on ArgumentError {
        final vehicle = await _vehicles.vehicule(widget.vehicleId);
        if (vehicle == null) throw StateError('Véhicule introuvable.');
        confirmed = await _confirmLowerMileage(vehicle.kilometrageActuel, km);
        if (!confirmed || !mounted) return;
        await _readings.modifier(
          corrected,
          confirmationKmInferieur: true,
        );
      }
      await _load();
    } on DatabaseException {
      if (mounted) _showSaveError();
    } on ArgumentError {
      if (mounted) _showSaveError();
    } on StateError {
      if (mounted) _showSaveError();
    } finally {
      controller.dispose();
    }
  }

  Future<void> _deleteReading(ReleveKilometrique reading) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('delete_reading')),
        content: Text(strings.t('delete_reading_warning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _readings.supprimer(reading.id);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('reading_deleted'))),
        );
      }
    } on DatabaseException {
      if (mounted) _showSaveError();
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
          if (_pace <= 0)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 8,
                end: 8,
                bottom: 12,
              ),
              child: Text(
                strings.t('insufficient_history'),
                style: Theme.of(context).textTheme.bodySmall,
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
                  onPressed: _saving ? null : _scan,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(strings.t('camera_scan')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                            _photo = null;
                            _candidates = [];
                            _scanMessage = null;
                          }),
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
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(1950),
                        lastDate: now,
                        initialDate:
                            _readingDate.isAfter(now) ? now : _readingDate,
                      );
                      if (picked != null && mounted) {
                        setState(() => _readingDate = picked);
                      }
                    },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                '${strings.t('reading_date')}: ${_formatDate(_readingDate)}',
              ),
            ),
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
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(strings.t('save')),
          ),
          if (_historyError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _historyError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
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
              trailing: PopupMenuButton<String>(
                enabled: !_saving,
                onSelected: (action) {
                  if (action == 'edit') {
                    _editReading(reading);
                  } else {
                    _deleteReading(reading);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(strings.t('edit')),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(strings.t('delete')),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
