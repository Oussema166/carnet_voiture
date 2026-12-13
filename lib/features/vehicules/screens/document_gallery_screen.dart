import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/localization/app_strings.dart';
import '../data/document_repository.dart';
import '../logic/enums.dart';
import '../models/document.dart';
import '../services/image_compressor.dart';
import '../services/ocr_service.dart';
import 'document_viewer_screen.dart';

class DocumentGalleryScreen extends StatefulWidget {
  const DocumentGalleryScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  State<DocumentGalleryScreen> createState() => _DocumentGalleryScreenState();
}

class _DocumentGalleryScreenState extends State<DocumentGalleryScreen> {
  final _repository = DocumentRepository();
  final _compressor = ImageCompressor();
  final _ocr = OcrService();
  DocumentType? _filter;
  late Future<List<DocumentVehicule>> _future;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _ocr.dispose();
    super.dispose();
  }

  void _reload() {
    setState(
      () => _future = _repository.documents(
        vehiculeId: widget.vehicleId,
        type: _filter,
      ),
    );
  }

  Future<void> _captureOrImport({required bool camera}) async {
    if (camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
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
    final picker = ImagePicker();
    final images = <XFile>[];
    if (camera) {
      while (mounted) {
        XFile? photo;
        try {
          photo = await picker.pickImage(
            source: ImageSource.camera,
            preferredCameraDevice: CameraDevice.rear,
            imageQuality: 100,
          );
        } on PlatformException {
          _showScanMessage();
          return;
        }
        if (!mounted) return;
        if (photo == null) break;
        images.add(photo);
        if (!await _askForAnotherPage(images.length)) break;
      }
    } else {
      try {
        images.addAll(await picker.pickMultiImage());
      } on PlatformException {
        _showScanMessage();
        return;
      }
      if (!mounted) return;
    }
    if (images.isEmpty) return;

    setState(() => _processing = true);
    try {
      final paths = <String>[];
      for (final image in images) {
        paths.add(await _compressor.compress(image.path));
      }
      if (!mounted) return;
      final results = <OcrDocumentResult>[];
      try {
        for (final path in paths) {
          results.add(await _ocr.documentFromImage(path));
        }
      } on PlatformException {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.of(context).t('ocr_unavailable')),
            ),
          );
        }
      }
      final dates = results.where((result) => result.expiration != null);
      final titles = results.where((result) => result.titleHint != null);
      final plates = results.where((result) => result.plate != null);
      final policyNumbers =
          results.where((result) => result.policyNumber != null);
      final insurers = results.where((result) => result.insurer != null);
      final ocr = OcrDocumentResult(
        text: results.map((result) => result.text).join('\n'),
        expiration: dates.isEmpty ? null : dates.first.expiration,
        titleHint: titles.isEmpty ? null : titles.first.titleHint,
        plate: plates.isEmpty ? null : plates.first.plate,
        policyNumber:
            policyNumbers.isEmpty ? null : policyNumbers.first.policyNumber,
        insurer: insurers.isEmpty ? null : insurers.first.insurer,
      );
      if (!mounted) return;
      final saved = await _showAddDialog(paths, ocr);
      if (!saved) {
        for (final path in paths) {
          await _compressor.deleteGenerated(path);
        }
      }
    } on FileSystemException {
      _showScanMessage();
    } on FormatException {
      _showScanMessage();
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _showScanMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).t('scan_failed'))),
    );
  }

  Future<bool> _askForAnotherPage(int pageNumber) async {
    final strings = AppStrings.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('${strings.t('document')} · $pageNumber'),
            content: Text(strings.t('capture_another_page')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.t('finish_scan')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.t('add_page')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<bool> _showAddDialog(
    List<String> paths,
    OcrDocumentResult ocr,
  ) async {
    final strings = AppStrings.of(context);
    var type = DocumentType.assurance;
    var saving = false;
    var saved = false;
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(
      text: ocr.titleHint ?? strings.t('document'),
    );
    DateTime? expiration = ocr.expiration;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.t('document_scan_hint'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (ocr.plate != null ||
                        ocr.policyNumber != null ||
                        ocr.insurer != null)
                      Card(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(strings.t('ocr_detected')),
                              if (ocr.plate != null)
                                Text('${strings.t('plate')}: ${ocr.plate}'),
                              if (ocr.policyNumber != null)
                                Text(
                                  '${strings.t('policy_number')}: ${ocr.policyNumber}',
                                ),
                              if (ocr.insurer != null)
                                Text(
                                  '${strings.t('insurer')}: ${ocr.insurer}',
                                ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: title,
                      decoration:
                          InputDecoration(labelText: strings.t('title')),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? strings.t('required')
                              : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<DocumentType>(
                      value: type,
                      decoration: InputDecoration(
                        labelText: strings.t('document_type'),
                      ),
                      items: [
                        for (final value in DocumentType.values)
                          DropdownMenuItem(
                            value: value,
                            child: Text(strings.t('doc_${value.storage}')),
                          ),
                      ],
                      onChanged: (value) =>
                          setSheetState(() => type = value ?? type),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime(now.year - 20),
                          lastDate: DateTime(now.year + 20),
                          initialDate: expiration ?? now,
                        );
                        if (picked != null) {
                          setSheetState(() => expiration = picked);
                        }
                      },
                      icon: const Icon(Icons.event),
                      label: Text(
                        expiration == null
                            ? strings.t('expiration_optional')
                            : '${expiration!.day.toString().padLeft(2, '0')}/${expiration!.month.toString().padLeft(2, '0')}/${expiration!.year}',
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setSheetState(() => saving = true);
                              try {
                                await _repository.creer(
                                  vehiculeId: widget.vehicleId,
                                  typeDocument: type,
                                  titre: title.text,
                                  cheminsFichiers: paths,
                                  dateExpiration: expiration,
                                );
                                saved = true;
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              } on DatabaseException {
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(sheetContext)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          strings.t('save_error'),
                                        ),
                                      ),
                                    );
                                }
                              } on ArgumentError {
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(sheetContext)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          strings.t('save_error'),
                                        ),
                                      ),
                                    );
                                }
                              } finally {
                                if (sheetContext.mounted && !saved) {
                                  setSheetState(() => saving = false);
                                }
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(strings.t('save')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      title.dispose();
    }
    if (mounted && saved) _reload();
    return saved;
  }

  Future<String?> _replaceDocument(
    DocumentVehicule document,
    int pageIndex,
  ) async {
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
    if (source == null) return null;
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(strings.t('camera_denied')),
              action: SnackBarAction(
                label: strings.t('open_settings'),
                onPressed: openAppSettings,
              ),
            ),
          );
        }
        return null;
      }
    }
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 100,
      );
    } on PlatformException {
      _showScanMessage();
      return null;
    }
    if (picked == null) return null;
    late final String compressed;
    try {
      compressed = await _compressor.compress(picked.path);
    } on FileSystemException {
      _showScanMessage();
      return null;
    } on FormatException {
      _showScanMessage();
      return null;
    }
    final pages = [...document.cheminsFichiers];
    if (pageIndex < 0 || pageIndex >= pages.length) return null;
    pages[pageIndex] = compressed;
    try {
      await _repository.modifier(document.copyWithPaths(pages));
    } on DatabaseException {
      await _compressor.deleteGenerated(compressed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('save_error'))),
        );
      }
      return null;
    } on StateError {
      await _compressor.deleteGenerated(compressed);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('save_error'))),
        );
      }
      return null;
    } on FileSystemException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.t('document_files_cleanup_warning')),
          ),
        );
      }
    }
    if (mounted) _reload();
    return compressed;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('documents')),
        actions: [
          IconButton(
            tooltip: strings.t('choose_gallery'),
            icon: const Icon(Icons.photo_library_outlined),
            onPressed: () => _captureOrImport(camera: false),
          ),
          PopupMenuButton<DocumentType?>(
            tooltip: strings.t('filter'),
            onSelected: (value) {
              _filter = value;
              _reload();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: null, child: Text(strings.t('all'))),
              for (final type in DocumentType.values)
                PopupMenuItem(
                  value: type,
                  child: Text(strings.t('doc_${type.storage}')),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _captureOrImport(camera: true),
        icon: const Icon(Icons.document_scanner_outlined),
        label: Text(strings.t('scan_document')),
      ),
      body: Stack(
        children: [
          FutureBuilder<List<DocumentVehicule>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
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
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final documents = snapshot.data!;
              if (documents.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.folder_open_outlined, size: 56),
                        const SizedBox(height: 12),
                        Text(strings.t('empty_documents')),
                        const SizedBox(height: 8),
                        Text(
                          strings.t('document_scan_hint'),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: .72,
                ),
                itemCount: documents.length,
                itemBuilder: (context, index) {
                  final document = documents[index];
                  final file = document.cheminsFichiers.isEmpty
                      ? null
                      : document.cheminsFichiers.first;
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DocumentViewerScreen(
                              document: document,
                              onReplace: (pageIndex) =>
                                  _replaceDocument(document, pageIndex),
                            ),
                          ),
                        );
                        if (mounted) _reload();
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: file != null && File(file).existsSync()
                                ? Image.file(File(file), fit: BoxFit.cover)
                                : const Icon(
                                    Icons.description_outlined,
                                    size: 48,
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  document.titre,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (document.dateExpiration != null)
                                  Chip(
                                    avatar: Icon(
                                      _expirationIcon(
                                        document.dateExpiration!,
                                      ),
                                      size: 16,
                                    ),
                                    label: Text(
                                      '${_expirationLabel(strings, document.dateExpiration!)} · ${document.dateExpiration!.day.toString().padLeft(2, '0')}/${document.dateExpiration!.month.toString().padLeft(2, '0')}/${document.dateExpiration!.year}',
                                      style: const TextStyle(
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          if (_processing)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surface.withOpacity(.8),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(strings.t('processing_scan')),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _expirationIcon(DateTime expiration) {
    final today = DateTime.now();
    final days = DateTime(expiration.year, expiration.month, expiration.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days < 0) return Icons.error_outline;
    if (days <= 30) return Icons.warning_amber_outlined;
    return Icons.check_circle_outline;
  }

  String _expirationLabel(AppStrings strings, DateTime expiration) {
    final today = DateTime.now();
    final days = DateTime(expiration.year, expiration.month, expiration.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days < 0) return strings.t('expired');
    if (days <= 30) return strings.t('expires_soon');
    return strings.t('up_to_date');
  }
}
