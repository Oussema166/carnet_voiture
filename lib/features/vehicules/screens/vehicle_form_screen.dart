import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/localization/app_strings.dart';
import '../data/vehicule_repository.dart';
import '../logic/enums.dart';
import '../logic/mileage_logic.dart';
import '../models/vehicule.dart';
import '../services/image_compressor.dart';
import '../services/vin_service.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({super.key, this.vehicle});
  final Vehicule? vehicle;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = VehiculeRepository();
  final _compressor = ImageCompressor();
  final _vinService = VinService();
  final _vin = TextEditingController();
  final _nickname = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _plate = TextEditingController();
  final _year = TextEditingController();
  final _hp = TextEditingController();
  final _mileage = TextEditingController(text: '0');
  FuelType? _fuel;
  String? _photo;
  bool _decoding = false;
  String? _vinStatus;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    if (v != null) {
      _nickname.text = v.nom;
      _brand.text = v.marque ?? '';
      _model.text = v.modele ?? '';
      _plate.text = v.immatriculation;
      _vin.text = v.numeroChassis ?? '';
      _year.text = v.annee?.toString() ?? '';
      _hp.text = v.puissanceFiscale?.toString() ?? '';
      _mileage.text = v.kilometrageActuel.toString();
      _fuel = v.carburant;
      _photo = v.photoChemin;
    }
  }

  @override
  void dispose() {
    _vinService.dispose();
    _vin.dispose();
    _nickname.dispose();
    _brand.dispose();
    _model.dispose();
    _plate.dispose();
    _year.dispose();
    _hp.dispose();
    _mileage.dispose();
    super.dispose();
  }

  Future<void> _decodeVin() async {
    if (!VinService.validVin(_vin.text)) {
      setState(() => _vinStatus = AppStrings.of(context).t('vin_invalid'));
      return;
    }
    setState(() => _decoding = true);
    final result = await _vinService.decode(_vin.text);
    if (!mounted) return;
    setState(() {
      _decoding = false;
      if (result == null || !result.hasPrefilledData) {
        _vinStatus = AppStrings.of(context).t('vin_status_manual');
      } else {
        if (result.marque != null) _brand.text = result.marque!;
        if (result.modele != null) _model.text = result.modele!;
        if (result.annee != null) _year.text = result.annee.toString();
        _fuel = result.carburant ?? _fuel;
        _vinStatus =
            '${AppStrings.of(context).t('vin_status_prefilled')}${result.engineInfo == null ? '' : ' ${result.engineInfo}'}';
      }
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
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
    }
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 100,
      );
      if (file == null) return;
      final path = await _compressor.compress(file.path);
      if (mounted) setState(() => _photo = path);
    } on PlatformException {
      _showPhotoError();
    } on FileSystemException {
      _showPhotoError();
    } on FormatException {
      _showPhotoError();
    }
  }

  void _showPhotoError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).t('photo_error'))),
    );
  }

  Future<void> _choosePhotoSource() async {
    final strings = AppStrings.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(strings.t('take_photo')),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(strings.t('choose_gallery')),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _pickPhoto(source);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final mileage = MileageLogic.parseMileage(_mileage.text) ?? 0;
    if (mileage < 0) return;
    try {
      if (widget.vehicle == null) {
        await _repository.creer(
          nom: _nickname.text,
          immatriculation: _plate.text,
          marque: _brand.text,
          modele: _model.text,
          numeroChassis: _vin.text.trim().isEmpty ? null : _vin.text.trim(),
          annee: int.tryParse(_year.text),
          carburant: _fuel,
          puissanceFiscale: int.tryParse(_hp.text),
          kilometrageActuel: mileage,
          photoChemin: _photo,
        );
      } else {
        final previous = widget.vehicle!;
        await _repository.modifier(
          Vehicule(
            id: previous.id,
            nom: _nickname.text,
            marque: _optionalText(_brand.text),
            modele: _optionalText(_model.text),
            immatriculation: _plate.text,
            numeroChassis: _optionalText(_vin.text)?.toUpperCase(),
            annee: int.tryParse(_year.text),
            carburant: _fuel,
            puissanceFiscale: int.tryParse(_hp.text),
            kilometrageActuel: previous.kilometrageActuel,
            photoChemin: _photo,
            archive: previous.archive,
            dateCreation: previous.dateCreation,
          ),
        );
      }
    } on DatabaseException catch (error) {
      if (!mounted) return;
      if (error.isUniqueConstraintError()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).t('duplicate_plate'))),
        );
      } else {
        rethrow;
      }
      return;
    } on FileSystemException {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final warning = AppStrings.of(context).t('file_cleanup_warning');
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(warning)));
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  String? _optionalText(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.vehicle == null ? strings.t('add_vehicle') : strings.t('edit'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nickname,
              decoration: InputDecoration(labelText: strings.t('nickname')),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? strings.t('required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _vin,
              decoration: InputDecoration(
                labelText: strings.t('chassis'),
                suffixIcon: _decoding
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.travel_explore),
                        onPressed: _decodeVin,
                      ),
              ),
              onChanged: (_) => setState(() => _vinStatus = null),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _decodeVin(),
              validator: (value) {
                final vin = value?.trim() ?? '';
                if (vin.isNotEmpty && vin.length != 17) {
                  return strings.t('vin_length_error');
                }
                return null;
              },
            ),
            if (_vinStatus != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_vinStatus!),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _brand,
              decoration: InputDecoration(labelText: strings.t('brand')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _model,
              decoration: InputDecoration(labelText: strings.t('model')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _plate,
              decoration: InputDecoration(labelText: strings.t('plate')),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? strings.t('required') : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _year,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: strings.t('year')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _hp,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: strings.t('horsepower'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<FuelType>(
              value: _fuel,
              decoration: InputDecoration(labelText: strings.t('fuel')),
              items: [
                for (final fuel in FuelType.values)
                  DropdownMenuItem(
                    value: fuel,
                    child: Text(strings.t('fuel_${fuel.storage}')),
                  ),
              ],
              onChanged: (value) => setState(() => _fuel = value),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _mileage,
              keyboardType: TextInputType.number,
              readOnly: widget.vehicle != null,
              decoration: InputDecoration(
                labelText: strings.t('mileage'),
                helperText: widget.vehicle == null
                    ? null
                    : strings.t('mileage_edit_hint'),
              ),
              validator: (value) {
                final km = MileageLogic.parseMileage(value);
                return km == null || km < 0
                    ? strings.t('mileage_positive')
                    : null;
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _choosePhotoSource,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(strings.t('vehicle_photo')),
            ),
            if (_photo != null && File(_photo!).existsSync())
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    File(_photo!),
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(strings.t('save'))),
          ],
        ),
      ),
    );
  }
}
