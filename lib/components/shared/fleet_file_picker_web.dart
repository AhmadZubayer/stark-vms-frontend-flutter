import 'package:file_selector/file_selector.dart';
import 'package:file_selector_web/file_selector_web.dart';

Future<XFile?> selectFleetFile(List<XTypeGroup> types) =>
    FileSelectorWeb().openFile(acceptedTypeGroups: types);
