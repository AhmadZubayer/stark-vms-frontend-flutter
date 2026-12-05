import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../components/shared/attachment_fields.dart';
import '../../../components/shared/fleet_files.dart';
import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';
import '../../documents/data/document_repository.dart';
import '../../documents/widgets/document_editor.dart';
import '../../documents/widgets/document_review_fields.dart';

class VehicleAttachmentReview {
  final _fields = <String, Json>{};
  String? _editing;

  void validate(PendingAttachments pending) {
    if (_editing != null) {
      throw const ApiException('Apply or cancel document edits before saving.');
    }
    for (final type in documentTypes.keys) {
      final file = pending.attachment(type);
      if (file != null && !_fields.containsKey(file.id)) {
        throw const ApiException(
          'Review the attached documents before saving.',
        );
      }
    }
  }

  Json details(String uploadId) => _fields[uploadId]!;
}

class VehicleDocumentAttachments extends StatefulWidget {
  const VehicleDocumentAttachments({
    super.key,
    required this.pending,
    required this.review,
    required this.repository,
    required this.enabled,
    this.pickFile = pickFleetFile,
  });

  final PendingAttachments pending;
  final VehicleAttachmentReview review;
  final DocumentRepository repository;
  final bool enabled;
  final Future<XFile?> Function(FleetFileKind) pickFile;

  @override
  State<VehicleDocumentAttachments> createState() =>
      _VehicleDocumentAttachmentsState();
}

class _VehicleDocumentAttachmentsState
    extends State<VehicleDocumentAttachments> {
  String? _scanning;
  final _failed = <String>{};

  Future<void> _scan(String type, XFile file, String id) async {
    if (type == 'PHOTO') return;
    setState(() {
      _scanning = id;
      _failed.remove(id);
    });
    try {
      final suggestions = await widget.repository.scan(file, type: type);
      if (mounted) widget.review._fields[id] = suggestions;
    } catch (_) {
      if (mounted) _failed.add(id);
    } finally {
      if (mounted) setState(() => _scanning = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled =
        widget.enabled && _scanning == null && widget.review._editing == null;
    return AttachmentFields(
      pending: widget.pending,
      enabled: enabled,
      pickFile: widget.pickFile,
      onChanged: () => setState(() {}),
      onPicked: _scan,
      detail: (field) => _review(field.type, enabled),
      fields: [
        (type: 'PHOTO', label: 'Vehicle photo', kind: FleetFileKind.photo),
        for (final entry in documentTypes.entries)
          (type: entry.key, label: entry.value, kind: FleetFileKind.document),
      ],
    );
  }

  Widget? _review(String type, bool enabled) {
    if (type == 'PHOTO') return null;
    final attachment = widget.pending.attachment(type);
    if (attachment == null) return null;
    final id = attachment.id;
    final pending = _scanning == id;
    final editing = widget.review._editing == id;
    final failed = _failed.contains(id);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'OCR suggestions',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (!pending && !editing)
                  TextButton(
                    onPressed: enabled
                        ? () => setState(() => widget.review._editing = id)
                        : null,
                    child: Text(failed ? 'Enter details' : 'Edit'),
                  ),
              ],
            ),
            if (pending) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              const Text('Scanning document…'),
            ] else if (editing)
              EditDocumentReviewFields(
                suggestions: widget.review._fields[id] ?? const {},
                onApply: (values) => setState(() {
                  widget.review._fields[id] = values;
                  widget.review._editing = null;
                  _failed.remove(id);
                }),
                onCancel: () => setState(() => widget.review._editing = null),
              )
            else if (failed) ...[
              const Text(
                'Could not scan the document. Retry or enter its details.',
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: enabled
                      ? () => _scan(type, attachment.file, id)
                      : null,
                  child: const Text('Retry scan'),
                ),
              ),
            ] else if (widget.review._fields[id] case final details?)
              DocumentReviewFields(suggestions: details),
          ],
        ),
      ),
    );
  }
}
