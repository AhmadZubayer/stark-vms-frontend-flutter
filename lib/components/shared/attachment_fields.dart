import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'file_upload_field.dart';
import 'fleet_files.dart';

typedef AttachmentField = ({String type, String label, FleetFileKind kind});

class PendingAttachments {
  final Map<String, ({XFile file, String id})> _files = {};
  bool picking = false;

  ({XFile file, String id})? attachment(String type) => _files[type];

  Future<void> save(Future<void> Function(String, XFile, String) upload) async {
    for (final entry in _files.entries.toList()) {
      await upload(entry.key, entry.value.file, entry.value.id);
      _files.remove(entry.key);
    }
  }
}

class AttachmentFields extends StatefulWidget {
  const AttachmentFields({
    super.key,
    required this.fields,
    required this.pending,
    required this.enabled,
    this.onChanged,
    this.onPicked,
    this.detail,
    this.pickFile = pickFleetFile,
  });
  final List<AttachmentField> fields;
  final PendingAttachments pending;
  final bool enabled;
  final VoidCallback? onChanged;
  final Future<void> Function(String type, XFile file, String id)? onPicked;
  final Future<XFile?> Function(FleetFileKind) pickFile;
  final Widget? Function(AttachmentField field)? detail;

  @override
  State<AttachmentFields> createState() => _AttachmentFieldsState();
}

class _AttachmentFieldsState extends State<AttachmentFields> {
  String? _error;

  Future<void> _pick(AttachmentField field) async {
    setState(() {
      widget.pending.picking = true;
      _error = null;
    });
    try {
      final file = await widget.pickFile(field.kind);
      if (file != null && mounted) {
        final id = newUploadId();
        setState(() {
          widget.pending._files[field.type] = (file: file, id: id);
        });
        widget.onChanged?.call();
        await widget.onPicked?.call(field.type, file, id);
      }
    } catch (error) {
      if (mounted) _error = '$error';
    } finally {
      widget.pending.picking = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Attachments (optional)',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      for (final field in widget.fields) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FileUploadField(
            label: field.label,
            filename: widget.pending.attachment(field.type)?.file.name,
            prompt: switch (field.kind) {
              FleetFileKind.photo => 'Choose a photo • resized to 1 MB',
              FleetFileKind.pdf => 'Choose a PDF up to 5 MB',
              FleetFileKind.document => 'Choose a PDF, JPG or PNG up to 5 MB',
            },
            onPick: !widget.enabled || widget.pending.picking
                ? null
                : () => _pick(field),
          ),
        ),
        if (widget.pending.attachment(field.type) != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: widget.enabled && !widget.pending.picking
                  ? () {
                      setState(() => widget.pending._files.remove(field.type));
                      widget.onChanged?.call();
                    }
                  : null,
              child: Text('Remove ${field.label.toLowerCase()}'),
            ),
          ),
        ?widget.detail?.call(field),
      ],
      if (widget.pending.picking) const LinearProgressIndicator(),
      if (_error case final error?)
        Text(
          error,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ],
  );
}
