import 'package:file_selector/file_selector.dart';

const documentFileTypes = [
  XTypeGroup(
    label: 'Vehicle documents',
    extensions: ['pdf', 'jpg', 'jpeg', 'png'],
    mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
    uniformTypeIdentifiers: ['com.adobe.pdf', 'public.jpeg', 'public.png'],
  ),
];

Future<XFile?> pickDocumentFile() =>
    openFile(acceptedTypeGroups: documentFileTypes);
