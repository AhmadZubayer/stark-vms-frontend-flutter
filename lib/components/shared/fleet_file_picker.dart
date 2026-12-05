import 'package:file_selector/file_selector.dart';

Future<XFile?> selectFleetFile(List<XTypeGroup> types) =>
    openFile(acceptedTypeGroups: types);
