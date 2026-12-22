import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../firebase_options.dart';
import 'avatar_codec.dart';
import 'firebase_setup.dart';

abstract interface class PhotoStorage {
  Future<String> upload(String uid, Uint8List png);
  Future<void> remove(String uid, String url);
}

/// Accept links only for this bucket and this user's versioned thumbnail.
String? photoPath(String uid, String url) {
  if (url.isEmpty ||
      url.length > 2048 ||
      !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(uid)) {
    return null;
  }
  final bucket = useEmulators
      ? demoBucket
      : DefaultFirebaseOptions.currentPlatform.storageBucket;
  final origin = useEmulators
      ? 'http://127.0.0.1:9199'
      : 'https://firebasestorage.googleapis.com';
  final prefix = '$origin/v0/b/$bucket/o/profile_photos%2F$uid%2F';
  if (!url.startsWith(prefix)) return null;
  final tail = url.substring(prefix.length);
  final match = RegExp(r'^([0-9a-f]{32}\.png)\?alt=media&token=[A-Za-z0-9_-]+$')
      .firstMatch(tail);
  return match == null ? null : 'profile_photos/$uid/${match[1]}';
}

class FirebasePhotoStorage implements PhotoStorage {
  const FirebasePhotoStorage();

  @override
  Future<String> upload(String uid, Uint8List png) async {
    AvatarCodec.validate(png);
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final ref = FirebaseStorage.instance.ref('profile_photos/$uid/$id.png');
    await ref.putData(
      png,
      SettableMetadata(
        contentType: 'image/png',
        cacheControl: 'private,max-age=3600',
      ),
    );
    try {
      final url = await ref.getDownloadURL();
      if (photoPath(uid, url) != ref.fullPath) {
        throw const FormatException('Unexpected Storage URL');
      }
      return url;
    } catch (_) {
      // No Firestore write has started yet.
      try {
        await ref.delete();
      } catch (_) {}
      rethrow;
    }
  }

  @override
  Future<void> remove(String uid, String url) async {
    final path = photoPath(uid, url);
    if (path == null) return;
    try {
      await FirebaseStorage.instance.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
