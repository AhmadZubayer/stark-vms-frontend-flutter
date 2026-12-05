import 'dart:js_interop';

import 'package:url_launcher/url_launcher.dart';

@JS('window.open')
external _DownloadWindow? _open(JSString url, JSString target);

extension type _DownloadWindow(JSObject _) implements JSObject {
  external set opener(JSObject? value);
  external _DownloadLocation get location;
  external void close();
}

extension type _DownloadLocation(JSObject _) implements JSObject {
  external void replace(JSString url);
}

Future<void> launchSignedDownload(
  Future<Uri> Function() sign,
  bool Function() isMounted,
) async {
  final tab = _open('about:blank'.toJS, '_blank'.toJS);
  if (tab != null) tab.opener = null;
  try {
    final uri = await sign();
    if (!isMounted()) {
      tab?.close();
      return;
    }
    if (tab != null) {
      tab.location.replace(uri.toString().toJS);
    } else if (!await launchUrl(uri, webOnlyWindowName: '_self')) {
      throw StateError('Could not open the download.');
    }
  } catch (_) {
    tab?.close();
    rethrow;
  }
}
