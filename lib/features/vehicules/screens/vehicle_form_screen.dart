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
import '../data/document_repository.dart';
import '../models/document.dart';
import '../models/vehicule.dart';
import '../services/image_compressor.dart';
import '../services/ocr_service.dart';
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
  final _documents = DocumentRepository();
  final _compressor = ImageCompressor();
  final _vinService = VinService();
  final _ocrService = OcrService();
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
  String? _registrationDocumentPath;
  bool _decoding = false;
  bool _saving = false;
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
    _ocrService.dispose();
    _vin.dispose();
    _nickname.dispose();
    _brand.dispose();
    _model.dispose();
    _plate.dispose();
    _year.dispose();
    _hp.dispose();
    _mileage.dispose();
    final pendingDocument = _registrationDocumentPath;
    if (pendingDocument != null) {
      _compressor.deleteGenerated(pendingDocument);
    }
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

  Future<void> _scanVin() async {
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
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 100,
      );
      if (file == null) return;
      setState(() => _decoding = true);
      final vin = await _ocrService.vinFromImage(file.path);
      if (!mounted) return;
      setState(() {
        _decoding = false;
        if (vin == null) {
          _vinStatus = AppStrings.of(context).t('vin_invalid');
        } else {
          _vin.text = vin;
          _vinStatus = AppStrings.of(context).t('vin_status_prefilled');
        }
      });
      if (vin != null) await _decodeVin();
    } on PlatformException {
      if (mounted) {
        setState(() {
          _decoding = false;
          _vinStatus = AppStrings.of(context).t('scan_failed');
        });
      }
    }
  }

  Future<void> _scanRegistrationDocument() async {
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
    if (source == null || !mounted) return;
    if (source == ImageSource.camera) {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.t('camera_denied')),
            action: SnackBarAction(
              label: strings.t('open_settings'),
              onPressed: openAppSettings,
            ),
          ),
        );
        return;
      }
    }

    String? compressed;
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 100,
      );
      if (image == null || !mounted) return;
      setState(() => _decoding = true);
      compressed = await _compressor.compress(image.path);
      final result = await _ocrService.documentFromImage(compressed);
      if (!mounted) {
        await _compressor.deleteGenerated(compressed);
        return;
      }
      final previous = _registrationDocumentPath;
      setState(() {
        _registrationDocumentPath = compressed;
        if (result.plate != null) _plate.text = result.plate!;
        if (result.vin != null && VinService.validVin(result.vin!)) {
          _vin.text = result.vin!;
        }
        if (result.brand != null) _brand.text = result.brand!;
        if (result.model != null) _model.text = result.model!;
        if (result.year != null) _year.text = result.year.toString();
        if (result.horsepower != null) _hp.text = result.horsepower.toString();
        if (result.fuel != null) _fuel = result.fuel;
        if (_nickname.text.trim().isEmpty) {
          final vehicleName = [
            result.brand,
            result.model,
          ].whereType<String>().where((value) => value.isNotEmpty).join(' ');
          _nickname.text =
              vehicleName.isNotEmpty ? vehicleName : result.plate ?? '';
        }
        _vinStatus = strings.t('ocr_vehicle_review');
        _decoding = false;
      });
      if (previous != null) await _compressor.deleteGenerated(previous);
    } on PlatformException {
      if (compressed != null) await _compressor.deleteGenerated(compressed);
      if (mounted) {
        setState(() => _decoding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('scan_failed'))),
        );
      }
    } on FileSystemException {
      if (compressed != null) await _compressor.deleteGenerated(compressed);
      if (mounted) {
        setState(() => _decoding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('scan_failed'))),
        );
      }
    } on FormatException {
      if (compressed != null) await _compressor.deleteGenerated(compressed);
      if (mounted) {
        setState(() => _decoding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('scan_failed'))),
        );
      }
    }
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
      if (!mounted) {
        await _compressor.deleteGenerated(path);
        return;
      }
      final previous = _photo;
      setState(() => _photo = path);
      if (previous != null && previous != widget.vehicle?.photoChemin) {
        await _compressor.deleteGenerated(previous);
      }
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
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final strings = AppStrings.of(context);
    final registrationDocumentPath = _registrationDocumentPath;
    final mileage = MileageLogic.parseMileage(_mileage.text) ?? 0;
    if (mileage < 0) return;
    setState(() => _saving = true);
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
          document: registrationDocumentPath == null
              ? null
              : DocumentDraft(
                  typeDocument: DocumentType.carteGrise,
                  titre: strings.t('doc_carte_grise'),
                  cheminsFichiers: [registrationDocumentPath],
                  donneesExtraites: _registrationMetadata(),
                ),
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
        if (registrationDocumentPath != null) {
          await _documents.creer(
            vehiculeId: previous.id,
            typeDocument: DocumentType.carteGrise,
            titre: strings.t('doc_carte_grise'),
            cheminsFichiers: [registrationDocumentPath],
            donneesExtraites: _registrationMetadata(),
          );
        }
      }
    } on DatabaseException catch (error) {
      if (mounted) {
        final key =
            error.isUniqueConstraintError() ? 'duplicate_plate' : 'save_error';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t(key))),
        );
      }
      return;
    } on FileSystemException {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        final warning = strings.t('file_cleanup_warning');
        Navigator.pop(context, true);
        messenger.showSnackBar(SnackBar(content: Text(warning)));
      }
      return;
    } on ArgumentError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('invalid_vehicle'))),
        );
      }
      return;
    } on StateError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('vehicle_not_found'))),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    _registrationDocumentPath = null;
    if (mounted) Navigator.pop(context, true);
  }

  String? _optionalText(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, String> _registrationMetadata() {
    return {
      if (_plate.text.trim().isNotEmpty) 'immatriculation': _plate.text.trim(),
      if (_vin.text.trim().isNotEmpty) 'numeroChassis': _vin.text.trim(),
      if (_brand.text.trim().isNotEmpty) 'marque': _brand.text.trim(),
      if (_model.text.trim().isNotEmpty) 'modele': _model.text.trim(),
      if (int.tryParse(_year.text) != null)
        'annee': int.parse(_year.text).toString(),
      if (_fuel != null) 'carburant': _fuel!.storage,
      if (int.tryParse(_hp.text) != null)
        'puissanceFiscale': int.parse(_hp.text).toString(),
    };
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
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.t('scan_registration_title'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(strings.t('scan_registration_hint')),
                    const SizedBox(height: 10),
                    if (_registrationDocumentPath != null &&
                        File(_registrationDocumentPath!).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_registrationDocumentPath!),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    if (_registrationDocumentPath != null)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: _saving
                              ? null
                              : () async {
                                  final path = _registrationDocumentPath!;
                                  setState(() {
                                    _registrationDocumentPath = null;
                                  });
                                  await _compressor.deleteGenerated(path);
                                },
                          icon: const Icon(Icons.delete_outline),
                          label: Text(strings.t('remove_document')),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _decoding || _saving
                          ? null
                          : _scanRegistrationDocument,
                      icon: _decoding
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.document_scanner_outlined),
                      label: Text(
                        strings.t(
                          _decoding
                              ? 'processing_scan'
                              : 'scan_registration_action',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: strings.t('camera_scan'),
                            icon: const Icon(Icons.document_scanner_outlined),
                            onPressed: _scanVin,
                          ),
                          IconButton(
                            tooltip: strings.t('vin_status_manual'),
                            icon: const Icon(Icons.travel_explore),
                            onPressed: _decodeVin,
                          ),
                        ],
                      ),
              ),
              onChanged: (_) => setState(() => _vinStatus = null),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _decodeVin(),
              validator: (value) {
                final vin = value?.trim() ?? '';
                if (vin.isNotEmpty && !VinService.validVin(vin)) {
                  return strings.t('vin_invalid');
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
              initialValue: _fuel,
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
                  child: Stack(
                    children: [
                      Image.file(
                        File(_photo!),
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: IconButton.filledTonal(
                          tooltip: strings.t('remove_photo'),
                          onPressed: () async {
                            final selected = _photo;
                            setState(() => _photo = null);
                            if (selected != null &&
                                selected != widget.vehicle?.photoChemin) {
                              await _compressor.deleteGenerated(selected);
                            }
                          },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(strings.t(_saving ? 'saving' : 'save')),
          ),
        ),
      ),
    );
  }
}
