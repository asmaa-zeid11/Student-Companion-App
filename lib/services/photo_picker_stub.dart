import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

Future<Uint8List?> choosePhoto() async {
  final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (picked == null) return null;
  return picked.readAsBytes();
}
