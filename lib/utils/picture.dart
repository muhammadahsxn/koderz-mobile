/// Makes a small square JPEG from any picture, for the profile.
library;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

const _size = 400;

/// Cuts out the middle square. Null when the file can't be opened as a picture.
/// This also drops hidden data, such as where a photo was taken.
Future<Uint8List?> makeProfilePicture(Uint8List file) => compute(_make, file);

Uint8List? _make(Uint8List file) {
  img.Image? picture;
  try {
    picture = img.decodeImage(file);
  } catch (_) {
    return null; // a broken file
  }
  if (picture == null) return null;

  final square = img.copyResizeCropSquare(
    img.bakeOrientation(picture), // turns photos that were taken sideways
    size: _size,
    interpolation: img.Interpolation.average,
  );
  // White behind transparent pictures.
  final result = img.Image(width: _size, height: _size)
    ..clear(img.ColorRgb8(255, 255, 255));
  img.compositeImage(result, square);
  result.exif.clear();
  return img.encodeJpg(result, quality: 88);
}
