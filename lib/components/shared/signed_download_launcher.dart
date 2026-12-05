import 'package:url_launcher/url_launcher.dart';

Future<void> launchSignedDownload(
  Future<Uri> Function() sign,
  bool Function() isMounted,
) async {
  final uri = await sign();
  if (isMounted() && !await launchUrl(uri)) {
    throw StateError('Could not open the download.');
  }
}
