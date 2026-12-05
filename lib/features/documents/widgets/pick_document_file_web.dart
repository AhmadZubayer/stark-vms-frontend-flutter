import 'package:file_selector/file_selector.dart';
import 'package:file_selector_web/file_selector_web.dart';

import 'pick_document_file.dart' show documentFileTypes;

Future<XFile?> pickDocumentFile() =>
    FileSelectorWeb().openFile(acceptedTypeGroups: documentFileTypes);
