import 'dart:async';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:stark_vms_frontend/components/shared/document_viewer.dart';
import 'package:stark_vms_frontend/components/shared/fleet_files.dart';

void main() {
  test('large source photos are recompressed below 1 MiB', () async {
    final random = Random(11);
    final source = image.Image(width: 1300, height: 1300);
    for (final pixel in source) {
      pixel.setRgb(
        random.nextInt(256),
        random.nextInt(256),
        random.nextInt(256),
      );
    }
    final png = image.encodePng(source);
    expect(png.length, greaterThan(maxPhotoBytes));
    final resized = await resizeFleetPhoto(
      XFile.fromData(png, name: 'source.png'),
    );
    expect(await resized.length(), lessThanOrEqualTo(maxPhotoBytes));
    expect(image.decodeJpg(await resized.readAsBytes()), isNotNull);
    expect(resized.mimeType, 'image/jpeg');
  });

  test('preview preserves the signed token and removes attachment mode', () {
    final uri = Uri.parse(
      'https://example.test/object?token=test-token&download=photo.jpg',
    );
    expect(inlineFileUrl(uri).queryParameters, {'token': 'test-token'});
  });

  testWidgets(
    'document modal is 60 percent wide and has separate close and download controls',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1000, 800);
      addTearDown(tester.view.reset);
      final link = Completer<Uri>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDocumentViewer(
                  context,
                  title: 'Registration',
                  sign: () => link.future,
                  pdf: true,
                ),
                child: const Text('View document'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('View document'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final close = find.byTooltip('Close document');
      final download = find.byTooltip('Download');
      expect(tester.getTopLeft(close).dx, greaterThan(199));
      expect(tester.getBottomRight(download).dx, lessThan(801));
      expect(tester.getTopLeft(close).dy, lessThan(50));
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(download, findsNothing);
    },
  );
}
