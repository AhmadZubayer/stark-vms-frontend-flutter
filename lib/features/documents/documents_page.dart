import 'package:flutter/material.dart';

import '../../components/layout/fleet_page.dart';
import '../../components/shared/record_card.dart';
import 'widgets/document_records.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key, this.expiry});

  final String? expiry;

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final _records = GlobalKey<DocumentRecordsState>();

  @override
  Widget build(BuildContext context) => FleetPage(
    title: 'Documents',
    actions: [
      FilledButton.icon(
        onPressed: () => runAction(context, () async {
          await _records.currentState?.upload();
        }),
        icon: const Icon(Icons.upload_file, size: 18),
        label: const Text('Upload document'),
      ),
    ],
    child: DocumentRecords(key: _records, expiry: widget.expiry),
  );
}
