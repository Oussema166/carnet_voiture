import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/localization/app_strings.dart';
import '../data/document_repository.dart';
import '../logic/enums.dart';
import '../models/document.dart';

class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.document,
    required this.onReplace,
  });
  final DocumentVehicule document;
  final Future<String?> Function(int pageIndex) onReplace;

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  var _page = 0;
  final _repository = DocumentRepository();
  late String _title;
  late DocumentType _type;
  DateTime? _expiration;
  late List<String> _pages;
  late Map<String, String> _metadata;

  @override
  void initState() {
    super.initState();
    _title = widget.document.titre;
    _type = widget.document.typeDocument;
    _expiration = widget.document.dateExpiration;
    _pages = [...widget.document.cheminsFichiers];
    _metadata = {...widget.document.donneesExtraites};
  }

  Future<void> _delete() async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(strings.t('delete_document')),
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
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repository.supprimer(widget.document.id);
    } on DatabaseException {
      if (mounted) _showSaveError();
      return;
    } on FileSystemException {
      if (mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(strings.t('document_files_cleanup_warning')),
          ),
        );
      }
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _edit() async {
    final strings = AppStrings.of(context);
    final controller = TextEditingController(text: _title);
    final plateController = TextEditingController(
      text: _metadata['immatriculation'] ?? '',
    );
    final policyController = TextEditingController(
      text: _metadata['numeroPolice'] ?? '',
    );
    final insurerController = TextEditingController(
      text: _metadata['assureur'] ?? '',
    );
    final formKey = GlobalKey<FormState>();
    var type = _type;
    var expiration = _expiration;
    final details = await showDialog<
        ({
          String title,
          DocumentType type,
          DateTime? expiration,
          Map<String, String> metadata,
        })>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(strings.t('edit')),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: controller,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: strings.t('title'),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? strings.t('required')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: plateController,
                    decoration: InputDecoration(
                      labelText: strings.t('plate'),
                    ),
                  ),
                  TextFormField(
                    controller: policyController,
                    decoration: InputDecoration(
                      labelText: strings.t('policy_number'),
                    ),
                  ),
                  TextFormField(
                    controller: insurerController,
                    decoration: InputDecoration(
                      labelText: strings.t('insurer'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<DocumentType>(
                    initialValue: type,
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
                    onChanged: (value) {
                      if (value != null) setDialogState(() => type = value);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final now = DateTime.now();
                            final selected = await showDatePicker(
                              context: context,
                              firstDate: DateTime(now.year - 20),
                              lastDate: DateTime(now.year + 20),
                              initialDate: expiration ?? now,
                            );
                            if (selected != null) {
                              setDialogState(() => expiration = selected);
                            }
                          },
                          icon: const Icon(Icons.event_outlined),
                          label: Text(
                            expiration == null
                                ? strings.t('expiration_optional')
                                : _formatDate(expiration!),
                          ),
                        ),
                      ),
                      if (expiration != null)
                        IconButton(
                          tooltip: strings.t('remove_expiration'),
                          onPressed: () =>
                              setDialogState(() => expiration = null),
                          icon: const Icon(Icons.clear),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.t('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final metadata = {..._metadata};
                for (final entry in {
                  'immatriculation': plateController.text,
                  'numeroPolice': policyController.text,
                  'assureur': insurerController.text,
                }.entries) {
                  final value = entry.value.trim();
                  if (value.isEmpty) {
                    metadata.remove(entry.key);
                  } else {
                    metadata[entry.key] = value;
                  }
                }
                Navigator.pop(
                  dialogContext,
                  (
                    title: controller.text.trim(),
                    type: type,
                    expiration: expiration,
                    metadata: metadata,
                  ),
                );
              },
              child: Text(strings.t('save')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    plateController.dispose();
    policyController.dispose();
    insurerController.dispose();
    if (details != null) {
      try {
        await _repository.modifier(
          widget.document.copyWithDetails(
            title: details.title,
            type: details.type,
            expiration: details.expiration,
            metadata: details.metadata,
          ),
        );
        if (mounted) {
          setState(() {
            _title = details.title;
            _type = details.type;
            _expiration = details.expiration;
            _metadata = details.metadata;
          });
        }
      } on DatabaseException {
        if (mounted) _showSaveError();
      } on StateError {
        if (mounted) _showSaveError();
      } on FileSystemException {
        if (mounted) {
          setState(() {
            _title = details.title;
            _type = details.type;
            _expiration = details.expiration;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                strings.t('document_files_cleanup_warning'),
              ),
            ),
          );
        }
      }
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).t('save_error'))),
    );
  }

  Future<void> _showMetadata() async {
    final strings = AppStrings.of(context);
    final labels = {
      'immatriculation': strings.t('plate'),
      'numeroPolice': strings.t('policy_number'),
      'assureur': strings.t('insurer'),
      'numeroChassis': strings.t('chassis'),
      'marque': strings.t('brand'),
      'modele': strings.t('model'),
      'annee': strings.t('year'),
      'carburant': strings.t('fuel'),
      'puissanceFiscale': strings.t('horsepower'),
    };
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              strings.t('document_details'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final entry in _metadata.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(labels[entry.key] ?? entry.key),
                subtitle: Text(
                  entry.key == 'carburant'
                      ? strings.t('fuel_${entry.value}')
                      : entry.value,
                ),
              ),
            if (_metadata.isEmpty) Text(strings.t('no_extracted_data')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(_title),
        actions: [
          if (_metadata.isNotEmpty)
            IconButton(
              onPressed: _showMetadata,
              icon: const Icon(Icons.info_outline),
              tooltip: strings.t('document_details'),
            ),
          IconButton(
            onPressed: () async {
              final updated = await widget.onReplace(_pages.length);
              if (updated != null && mounted) {
                setState(() => _pages.add(updated));
              }
            },
            icon: const Icon(Icons.note_add_outlined),
            tooltip: strings.t('add_page'),
          ),
          IconButton(
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
            tooltip: strings.t('edit'),
          ),
          IconButton(
            onPressed: _pages.isEmpty
                ? null
                : () async {
                    final updated = await widget.onReplace(_page);
                    if (updated != null && mounted) {
                      setState(() => _pages[_page] = updated);
                    }
                  },
            icon: const Icon(Icons.swap_horiz),
            tooltip: strings.t('replace_page'),
          ),
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
            tooltip: strings.t('delete'),
          ),
        ],
      ),
      body: _pages.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: Colors.white70,
                    size: 64,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.t('no_pages'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      final updated = await widget.onReplace(0);
                      if (updated != null && mounted) {
                        setState(() => _pages.add(updated));
                      }
                    },
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(strings.t('add_page')),
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                InteractiveViewer(
                  panEnabled: true,
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: File(_pages[_page]).existsSync()
                        ? Image.file(File(_pages[_page]), fit: BoxFit.contain)
                        : Text(
                            strings.t('missing_document_page'),
                            style: const TextStyle(color: Colors.white),
                          ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${_page + 1} / ${_pages.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (_expiration != null) ...[
                            const SizedBox(width: 8),
                            Chip(
                              label: Text(
                                _formatDate(_expiration!),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (_pages.length > 1)
                        Row(
                          children: [
                            IconButton(
                              onPressed: _page == 0
                                  ? null
                                  : () => setState(() => _page--),
                              icon: const Icon(
                                Icons.chevron_left,
                                color: Colors.white,
                              ),
                            ),
                            IconButton(
                              onPressed: _page >= _pages.length - 1
                                  ? null
                                  : () => setState(() => _page++),
                              icon: const Icon(
                                Icons.chevron_right,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
