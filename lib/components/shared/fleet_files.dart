import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;

import '../../core/network/api_client.dart';
import 'fleet_file_picker.dart'
    if (dart.library.js_interop) 'fleet_file_picker_web.dart';

enum FleetFileKind { photo, pdf, document }

const maxPhotoBytes = 1024 * 1024;

const _photo = XTypeGroup(
  label: 'Photo',
  extensions: ['jpg', 'jpeg', 'png', 'webp'],
  mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
  uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'org.webmproject.webp'],
);
const _pdf = XTypeGroup(
  label: 'PDF',
  extensions: ['pdf'],
  mimeTypes: ['application/pdf'],
  uniformTypeIdentifiers: ['com.adobe.pdf'],
);
const _document = XTypeGroup(
  label: 'Document',
  extensions: ['pdf', 'jpg', 'jpeg', 'png'],
  mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
  uniformTypeIdentifiers: ['com.adobe.pdf', 'public.jpeg', 'public.png'],
);

Future<XFile?> pickFleetFile(FleetFileKind kind) async {
  final file = await selectFleetFile([
    switch (kind) {
      FleetFileKind.photo => _photo,
      FleetFileKind.pdf => _pdf,
      FleetFileKind.document => _document,
    },
  ]);
  if (file == null) return null;
  if (kind == FleetFileKind.photo) return resizeFleetPhoto(file);
  if (await file.length() > maxUploadBytes) {
    throw const ApiException('Choose a file no larger than 5 MB.');
  }
  return file;
}

Future<XFile> resizeFleetPhoto(XFile file) async {
  if (await file.length() > 30 * 1024 * 1024) {
    throw const ApiException('Choose a source image under 30 MB.');
  }
  final bytes = await compute(_encodePhoto, await file.readAsBytes());
  return XFile.fromData(bytes, name: 'photo.jpg', mimeType: 'image/jpeg');
}

Uint8List _encodePhoto(Uint8List bytes) {
  final source = image.decodeImage(bytes);
  if (source == null) {
    throw const ApiException('Choose a valid JPG, PNG or WebP photo.');
  }
  var photo = image.bakeOrientation(source);
  if (math.max(photo.width, photo.height) > 2048) {
    photo = photo.width >= photo.height
        ? image.copyResize(
            photo,
            width: 2048,
            interpolation: image.Interpolation.average,
          )
        : image.copyResize(
            photo,
            height: 2048,
            interpolation: image.Interpolation.average,
          );
  }
  while (true) {
    for (final quality in [88, 72, 55]) {
      final encoded = image.encodeJpg(photo, quality: quality);
      if (encoded.length <= maxPhotoBytes) return encoded;
    }
    photo = image.copyResize(
      photo,
      width: math.max(1, (photo.width * .75).floor()),
      height: math.max(1, (photo.height * .75).floor()),
      interpolation: image.Interpolation.average,
    );
  }
}

String newUploadId() {
  final random = math.Random.secure();
  final hex = List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
