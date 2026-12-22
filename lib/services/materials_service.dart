import 'dart:io';

import 'package:file_picker/file_picker.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../models/material_model.dart';

import 'firebase_setup.dart';
import '../firebase_options.dart';

bool isMaterialUrl(Uri uri) {
  final bucket = useEmulators
      ? demoBucket
      : DefaultFirebaseOptions.currentPlatform.storageBucket;
  final origin = useEmulators
      ? 'http://127.0.0.1:9199'
      : 'https://firebasestorage.googleapis.com';
  return uri.toString().startsWith('$origin/v0/b/$bucket/o/materials%2F');
}

class MaterialsService {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final Dio _dio;

  MaterialsService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    Dio? dio,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _dio = dio ?? Dio();

  Future<String> uploadMaterial({
    required PlatformFile file,
    required String title,
    required String courseName,
    required String fileType,
    required String uploadedBy,
  }) async {
    final extension = fileType.toLowerCase().replaceFirst('.', '');

    if (!['pdf', 'jpg', 'jpeg', 'png'].contains(extension)) {
      throw Exception('Unsupported file type.');
    }

    final length = await file.length();
    if (length != null && length > 25 * 1024 * 1024) {
      throw const FormatException('Choose a file up to 25 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 25 * 1024 * 1024) {
      throw Exception('Choose a non-empty file up to 25 MB.');
    }

    final id = _firestore.collection('materials').doc().id;
    final storageReference = _storage
        .ref()
        .child('materials')
        .child('$id.$extension');

    try {
      await storageReference.putData(
        bytes,
        SettableMetadata(
          customMetadata: {'uploadedBy': uploadedBy},
          contentType: _contentType(extension),
        ),
      );

      final fileUrl = await storageReference.getDownloadURL();

      final material = MaterialModel(
        id: id,
        title: title.trim(),
        courseName: courseName,
        fileType: extension,
        fileUrl: fileUrl,
        uploadedBy: uploadedBy,
      );

      await _firestore.collection('materials').doc(id).set(material.toMap());
      return id;
    } catch (_) {
      try {
        await storageReference.delete();
      } catch (_) {}
      rethrow;
    }
  }

  Stream<List<MaterialModel>> getMaterials() {
    return _firestore.collection('materials').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => MaterialModel.fromMap(doc.data(), documentId: doc.id))
          .toList();
    });
  }

  Future<File> downloadMaterial(MaterialModel material) async {
    if (!isMaterialUrl(Uri.parse(material.fileUrl)) ||
        !['pdf', 'jpg', 'jpeg', 'png'].contains(material.fileType)) {
      throw const FormatException('Invalid material.');
    }
    final directory = await getApplicationDocumentsDirectory();
    final materialsDirectory = Directory('${directory.path}/materials');

    if (!await materialsDirectory.exists()) {
      await materialsDirectory.create(recursive: true);
    }

    final safeName = material.title
        .replaceAll(RegExp(r'[\\\\/:*?"<>|]'), '_')
        .trim();
    final extension = material.fileType.toLowerCase().replaceFirst('.', '');
    final fileName = safeName.toLowerCase().endsWith('.$extension')
        ? safeName
        : '$safeName.$extension';
    final file = File('${materialsDirectory.path}/$fileName');

    await _dio.download(
      material.fileUrl,
      file.path,
      options: Options(
        followRedirects: true,
        receiveTimeout: const Duration(minutes: 2),
      ),
    );

    return file;
  }

  Future<void> deleteMaterial(String id) async {
    final documentReference = _firestore.collection('materials').doc(id);
    final document = await documentReference.get();

    if (!document.exists) return;

    final fileUrl = document.data()?['fileUrl']?.toString() ?? '';

    if (fileUrl.isNotEmpty) {
      await _storage.refFromURL(fileUrl).delete();
    }

    await documentReference.delete();
  }

  String _contentType(String extension) {
    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      default:
        return 'application/octet-stream';
    }
  }
}
