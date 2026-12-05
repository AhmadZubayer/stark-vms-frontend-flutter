import 'package:flutter/material.dart';

import '../../../components/shared/record_card.dart';

import '../../../components/shared/file_upload_field.dart';
import '../../../components/shared/fleet_files.dart';
import '../../../components/shared/document_viewer.dart';
import '../data/driver_repository.dart';

class DriverFiles extends StatelessWidget {
  const DriverFiles({
    super.key,
    required this.repository,
    required this.driver,
    required this.onChanged,
  });
  final DriverRepository repository;
  final int driver;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final file in const {
        'PHOTO': 'Photo',
        'NID_DOCUMENT': 'National ID',
        'LICENSE_DOCUMENT': 'License',
      }.entries)
        _DriverFile(repository, driver, file.key, file.value, onChanged),
    ],
  );
}

class _DriverFile extends StatefulWidget {
  const _DriverFile(
    this.repository,
    this.driver,
    this.type,
    this.label,
    this.onChanged,
  );
  final VoidCallback onChanged;
  final DriverRepository repository;
  final int driver;
  final String type;
  final String label;

  @override
  State<_DriverFile> createState() => _DriverFileState();
}

class _DriverFileState extends State<_DriverFile> {
  bool _busy = false;
  bool _failed = false;
  String? _filename;
  String? _message;

  Future<void> _handle(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _message = null;
    });
    try {
      await operation();
    } catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = '$error';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() => _handle(() async {
    final picked = await pickFleetFile(
      widget.type == 'PHOTO' ? FleetFileKind.photo : FleetFileKind.pdf,
    );
    if (picked == null || !mounted) return;
    await widget.repository.upload(widget.driver, widget.type, picked);
    if (mounted) {
      setState(() {
        _filename = picked.name;
        _message = null;
      });
      showToast(context, 'Driver file saved.');
      widget.onChanged();
    }
  });

  @override
  Widget build(BuildContext context) {
    final photo = widget.type == 'PHOTO';
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FileUploadField(
            label: widget.label,
            prompt: photo
                ? 'Choose a photo (resized to 1 MB)'
                : 'Choose a PDF up to 5 MB',
            filename: _filename,
            onPick: _busy ? null : _upload,
          ),
          if (_busy) const LinearProgressIndicator(),
          TextButton.icon(
            icon: const Icon(Icons.visibility_outlined, size: 16),
            label: Text(photo ? 'View photo' : 'View document'),
            onPressed: _busy
                ? null
                : () => _handle(
                    () => showDocumentViewer(
                      context,
                      title: widget.label,
                      pdf: !photo,
                      sign: () => widget.repository.download(
                        widget.driver,
                        widget.type,
                      ),
                    ),
                  ),
          ),
          if (_message case final message?)
            Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _failed
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurface,
              ),
            ),
        ],
      ),
    );
  }
}
