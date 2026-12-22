import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

// Selecting a file only prepares the preview. Save changes starts the upload.
Future<Uint8List?> choosePhoto() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/jpeg,image/png';
  final result = Completer<web.File?>();
  input.onchange = ((web.Event _) {
    if (!result.isCompleted) result.complete(input.files?.item(0));
  }).toJS;
  input.oncancel = ((web.Event _) {
    if (!result.isCompleted) result.complete(null);
  }).toJS;
  input.click();
  final file = await result.future;
  if (file == null) return null;
  if (file.size > 5 * 1024 * 1024) {
    throw const FormatException('Choose an image up to 5 MB.');
  }
  if (file.type != 'image/jpeg' && file.type != 'image/png') {
    throw const FormatException('Choose a JPG or PNG image.');
  }
  return (await file.arrayBuffer().toDart).toDart.asUint8List();
}
