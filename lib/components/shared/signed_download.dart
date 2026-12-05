import 'package:flutter/material.dart';

import 'signed_download_launcher.dart'
    if (dart.library.js_interop) 'signed_download_launcher_web.dart';

Future<void> showSignedDownload(
  BuildContext context,
  Future<Uri> Function() sign,
) => launchSignedDownload(sign, () => context.mounted);
