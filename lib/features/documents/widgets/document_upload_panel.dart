import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../components/shared/editor_panel.dart';
import '../../../components/shared/record_card.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';
import '../../vehicles/data/vehicle_repository.dart';
import '../../vehicles/widgets/inline_vehicle_picker.dart';
import '../data/document_repository.dart';
import 'document_editor.dart';
import 'document_review_fields.dart';
import 'pick_document_file.dart'
    if (dart.library.js_interop) 'pick_document_file_web.dart';

Future<void> openDocumentUpload(
  BuildContext context, {
  required DocumentRepository repository,
  required VehicleRepository vehicles,
  required VoidCallback onSaved,
  int? vehicleId,
  Future<XFile?> Function()? pickFile,
}) => showEditorPanel<void>(
  context,
  (_) =>
      _DocumentUploadPanel(repository, vehicles, onSaved, vehicleId, pickFile),
);

class _QueuedFile {
  _QueuedFile(this.file) : uploadId = _fileId();
  final XFile file;
  final String uploadId;
  Json details = {};
  bool scanned = false;
  bool saved = false;
  String? scanError;
  String? saveError;

  static String _fileId() {
    final random = Random.secure();
    final hex = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

enum _Step { choose, scanning, review, saving }

class _DocumentUploadPanel extends StatefulWidget {
  const _DocumentUploadPanel(
    this.repository,
    this.vehicles,
    this.onSaved,
    this.vehicleId,
    this.pickFile,
  );
  final DocumentRepository repository;
  final VehicleRepository vehicles;
  final VoidCallback onSaved;
  final int? vehicleId;
  final Future<XFile?> Function()? pickFile;

  @override
  State<_DocumentUploadPanel> createState() => _DocumentUploadPanelState();
}

class _DocumentUploadPanelState extends State<_DocumentUploadPanel> {
  final Map<String, _QueuedFile> _files = {};
  _Step _step = _Step.choose;
  int? _vehicle;
  String? _vehicleNumber;
  String? _editing;
  String? _fileError;
  int _processed = 0;
  int _total = 0;
  bool _pickingFile = false;

  bool get _busy => _step == _Step.scanning || _step == _Step.saving;
  bool get _anySaved => _files.values.any((file) => file.saved);

  @override
  void initState() {
    super.initState();
    final id = widget.vehicleId;
    if (id != null) {
      _vehicle = id;
      _loadNumber(id);
    }
  }

  Future<void> _loadNumber(int id) async {
    try {
      final row = await widget.vehicles.get(id);
      if (mounted && _vehicle == id) {
        setState(() => _vehicleNumber = row.text('vehicleNumber'));
      }
    } on ApiException {
      // The details page already selected this vehicle.
    }
  }

  Future<void> _pick(String type) async {
    setState(() {
      _pickingFile = true;
      _fileError = null;
    });
    try {
      final file = await (widget.pickFile?.call() ?? pickDocumentFile());
      if (file == null || !mounted) return;
      if (await file.length() > maxUploadBytes) {
        throw const ApiException('Choose a file no larger than 5 MB.');
      }
      if (mounted) setState(() => _files[type] = _QueuedFile(file));
    } catch (error) {
      if (mounted) setState(() => _fileError = '$error');
    } finally {
      if (mounted) setState(() => _pickingFile = false);
    }
  }

  Future<void> _scan() async {
    final vehicle = _vehicle!;
    final pending = _files.entries
        .where((entry) => !entry.value.saved && !entry.value.scanned)
        .toList();
    setState(() {
      _step = pending.isEmpty ? _Step.review : _Step.scanning;
      _processed = 0;
      _total = pending.length;
    });
    for (final entry in pending) {
      try {
        entry.value.details = await widget.repository.scan(
          entry.value.file,
          type: entry.key,
          vehicle: vehicle,
        );
        entry.value.scanError = null;
        entry.value.scanned = true;
      } catch (error) {
        entry.value.scanError = '$error';
      }
      if (!mounted) return;
      setState(() => _processed++);
    }
    if (mounted) setState(() => _step = _Step.review);
  }

  Future<void> _save() async {
    final vehicle = _vehicle!;
    final pending = _files.entries
        .where((entry) => !entry.value.saved)
        .toList();
    setState(() {
      _step = _Step.saving;
      _processed = 0;
      _total = pending.length;
    });
    var savedNow = 0;
    for (final entry in pending) {
      final file = entry.value;
      try {
        await widget.repository.upload(vehicle, file.file, {
          ...file.details,
          'type': entry.key,
          'confirmed': true,
        }, uploadId: file.uploadId);
        file.saved = true;
        file.saveError = null;
        savedNow++;
      } catch (error) {
        file.saveError = '$error';
      }
      if (!mounted) return;
      setState(() => _processed++);
    }
    if (savedNow > 0) {
      showToast(
        context,
        savedNow == 1 ? 'Document uploaded.' : '$savedNow documents uploaded.',
      );
      widget.onSaved();
    }
    if (_files.values.every((file) => file.saved)) {
      Navigator.pop(context);
    } else {
      setState(() => _step = _Step.review);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EditorPanel(
      title: 'Upload vehicle documents',
      canClose: !_busy && !_pickingFile,
      actions: [
        if (_step == _Step.choose && _vehicle != null)
          FilledButton(
            onPressed: _files.isEmpty || _pickingFile ? null : _scan,
            child: const Text('Next'),
          ),
        if (_step == _Step.review) ...[
          TextButton(
            onPressed: _editing == null
                ? () => setState(() => _step = _Step.choose)
                : null,
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: _editing == null ? _save : null,
            child: Text(_anySaved ? 'Retry remaining files' : 'Save documents'),
          ),
        ],
      ],
      child: switch (_step) {
        _Step.choose => _chooseFiles(),
        _Step.scanning => _progress('Scanning documents'),
        _Step.review => _review(),
        _Step.saving => _progress('Saving documents'),
      },
    );
  }

  Widget _chooseFiles() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.vehicleId == null)
          InlineVehiclePicker(
            repository: widget.vehicles,
            selectedId: _vehicle,
            selectedNumber: _vehicleNumber,
            enabled: !_pickingFile && !_anySaved,
            onSelected: (row) => setState(() {
              if (_vehicle != row.number('id')) {
                _files.updateAll((_, file) => _QueuedFile(file.file));
              }
              _vehicle = row.number('id');
              _vehicleNumber = row.text('vehicleNumber');
            }),
          )
        else
          Text(
            _vehicleNumber ?? 'Vehicle #$_vehicle',
            style: theme.textTheme.titleSmall,
          ),
        const SizedBox(height: 8),
        Text('Documents', style: theme.textTheme.titleSmall),
        const SizedBox(height: 3),
        Text(
          'PDF, JPG or PNG up to 5 MB each.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final type in documentTypes.entries) ...[
          _fileTile(type.key, type.value),
          const Divider(height: 1),
        ],
        if (_fileError case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              error,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
      ],
    );
  }

  Widget _fileTile(String type, String label) {
    final file = _files[type];
    return ListTile(
      key: ValueKey('pick-document-$type'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        file == null ? Icons.description_outlined : Icons.attach_file,
        size: 18,
      ),
      title: Text(label),
      subtitle: file == null
          ? null
          : Text(file.file.name, overflow: TextOverflow.ellipsis, maxLines: 1),
      trailing: file?.saved == true
          ? const Icon(Icons.check_rounded)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (file != null)
                  IconButton(
                    tooltip: 'Remove $label',
                    iconSize: 18,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _pickingFile
                        ? null
                        : () => setState(() => _files.remove(type)),
                  ),
                OutlinedButton(
                  onPressed: _pickingFile || _vehicle == null
                      ? null
                      : () => _pick(type),
                  child: Text(file == null ? 'Add' : 'Replace'),
                ),
              ],
            ),
    );
  }

  Widget _progress(String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        Text('$_processed of $_total complete'),
      ],
    ),
  );

  Widget _review() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Review document details',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(_vehicleNumber ?? 'Vehicle #$_vehicle'),
        const SizedBox(height: 12),
        for (final type in documentTypes.entries)
          if (_files[type.key] case final file?)
            _reviewCard(type.key, type.value, file),
      ],
    );
  }

  Widget _reviewCard(String type, String label, _QueuedFile file) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.titleSmall),
                      Text(
                        file.file.name,
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (file.saved)
                  const Text('Saved')
                else if (_editing != type)
                  TextButton(
                    onPressed: _editing == null
                        ? () => setState(() => _editing = type)
                        : null,
                    child: const Text('Edit'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (_editing == type)
              EditDocumentReviewFields(
                suggestions: file.details,
                onCancel: () => setState(() => _editing = null),
                onApply: (values) => setState(() {
                  file.details = values;
                  file.scanned = true;
                  file.scanError = null;
                  file.saveError = null;
                  _editing = null;
                }),
              )
            else
              DocumentReviewFields(suggestions: file.details),
            if (file.saveError ?? file.scanError case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
