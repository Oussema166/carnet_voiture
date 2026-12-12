import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../data/document_repository.dart';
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
  late String _title;
  late List<String> _pages;

  @override
  void initState() {
    super.initState();
    _title = widget.document.titre;
    _pages = [...widget.document.cheminsFichiers];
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
    if (confirmed == true) {
      await DocumentRepository().supprimer(widget.document.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _rename() async {
    final strings = AppStrings.of(context);
    final controller = TextEditingController(text: _title);
    final title = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(strings.t('title')),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(strings.t('save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title != null && title.trim().isNotEmpty) {
      await DocumentRepository().modifier(
        widget.document.copyWithTitle(title.trim()),
      );
      if (mounted) setState(() => _title = title.trim());
    }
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
          IconButton(
            onPressed: _rename,
            icon: const Icon(Icons.edit_outlined),
            tooltip: strings.t('title'),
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
              child: Text(
                strings.t('no_pages'),
                style: const TextStyle(color: Colors.white),
              ),
            )
          : Stack(
              children: [
                InteractiveViewer(
                  panEnabled: true,
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: Image.file(File(_pages[_page]), fit: BoxFit.contain),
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
                          if (widget.document.dateExpiration != null) ...[
                            const SizedBox(width: 8),
                            Chip(
                              label: Text(
                                '${widget.document.dateExpiration!.day.toString().padLeft(2, '0')}/${widget.document.dateExpiration!.month.toString().padLeft(2, '0')}/${widget.document.dateExpiration!.year}',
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
}
