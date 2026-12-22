import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// New uploads use raw PNG bytes. Legacy data URLs are read-only.
abstract final class AvatarCodec {
  static const prefix = 'data:image/png;base64,';
  static const maxBytes = 200000;
  static const edge = 180;

  static bool _png(Uint8List bytes) =>
      bytes.length >= 24 &&
      ByteData.sublistView(bytes).getUint32(0) == 0x89504e47 &&
      ByteData.sublistView(bytes).getUint32(4) == 0x0d0a1a0a;

  static bool _thumbnailSize(Uint8List bytes) {
    if (!_png(bytes)) return false;
    final header = ByteData.sublistView(bytes);
    return header.getUint32(12) == 0x49484452 &&
        header.getUint32(16) == edge &&
        header.getUint32(20) == edge;
  }

  static void validate(Uint8List png) {
    if (!_thumbnailSize(png) || png.length > maxBytes) {
      throw const FormatException('Choose a valid square thumbnail.');
    }
  }

  static Uint8List? decodeLegacy(String url) {
    if (url.length > 200000 || !url.startsWith(prefix)) return null;
    try {
      final bytes = base64Decode(url.substring(prefix.length));
      return _thumbnailSize(bytes) ? bytes : null;
    } on FormatException {
      return null;
    }
  }

  // On Flutter web, encoded ImageDescriptor.width/height are unsupported.
  // Read PNG IHDR or JPEG SOF before asking the engine to decode a large file.
  static (int, int) _dimensions(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    if (_png(bytes)) return (data.getUint32(16), data.getUint32(20));
    if (bytes.length > 3 && data.getUint16(0) == 0xffd8) {
      var pos = 2;
      while (pos < bytes.length && bytes[pos] == 0xff) {
        while (pos < bytes.length && bytes[pos] == 0xff) {
          pos++;
        }
        if (pos + 3 > bytes.length) break;
        final marker = bytes[pos++];
        if (marker == 0xda || marker == 0xd9) break;
        final size = data.getUint16(pos);
        if (size < 2 || pos + size > bytes.length) break;
        if (size >= 8 &&
            marker >= 0xc0 &&
            marker <= 0xcf &&
            marker != 0xc4 &&
            marker != 0xc8 &&
            marker != 0xcc) {
          return (data.getUint16(pos + 5), data.getUint16(pos + 3));
        }
        pos += size;
      }
    }
    throw const FormatException('Choose a valid JPG or PNG image.');
  }

  static Future<Uint8List> thumbnail(Uint8List input) async {
    if (input.length > 5 * 1024 * 1024) {
      throw const FormatException('Choose an image up to 5 MB.');
    }
    final (w, h) = _dimensions(input);
    if (w == 0 || h == 0 || math.max(w, h) > 16384 || w * h > 32000000) {
      throw const FormatException(
        'Choose a smaller image (up to 32 megapixels).',
      );
    }
    ui.Codec? codec;
    ui.Image? source;
    ui.Picture? picture;
    ui.Image? square;
    try {
      codec = await ui.instantiateImageCodec(
        input,
        targetWidth: math.min(w, 720),
        allowUpscaling: false,
      );
      source = (await codec.getNextFrame()).image;
      final side = math.min(source.width, source.height).toDouble();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImageRect(
        source,
        ui.Rect.fromLTWH(
          (source.width - side) / 2,
          (source.height - side) / 2,
          side,
          side,
        ),
        ui.Rect.fromLTWH(0, 0, edge.toDouble(), edge.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      picture = recorder.endRecording();
      square = await picture.toImage(edge, edge);
      final data = await square.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw const FormatException('Cannot resize this image.');
      }
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      if (bytes.length > maxBytes) {
        throw const FormatException('Choose a smaller photo.');
      }
      return bytes;
    } finally {
      square?.dispose();
      picture?.dispose();
      source?.dispose();
      codec?.dispose();
    }
  }
}
