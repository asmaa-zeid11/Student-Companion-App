import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/chat_model.dart';

/// Course group chat. [chatId] is the course document ID (course_01 ...).
class ChatService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final ImagePicker _picker = ImagePicker();

  static const _maxImageBytes = 5 * 1024 * 1024;

  Stream<List<ChatModel>> getMessagesStream(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => ChatModel.fromFirestore(doc)).toList(),
        );
  }

  Future<void> sendTextMessage({
    required String chatId,
    required String text,
    String? senderName,
  }) async {
    final user = _auth.currentUser;
    final clean = text.trim();
    if (user == null || clean.isEmpty) return;
    await _addMessage(
      chatId: chatId,
      uid: user.uid,
      senderName: senderName,
      type: 'text',
      text: clean,
      preview: clean,
    );
  }

  /// Returns false when the user cancelled the picker.
  /// Uses bytes (not dart:io File) so it works on web, Android and iOS.
  Future<bool> sendImageMessage({
    required String chatId,
    String? senderName,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (picked == null) return false;

    final bytes = await picked.readAsBytes();
    if (bytes.lengthInBytes > _maxImageBytes) {
      throw const FormatException('Choose an image up to 5 MB.');
    }
    final mime = picked.mimeType ?? 'image/jpeg';
    final ext = mime == 'image/png' ? 'png' : 'jpg';
    final ref = _storage.ref(
      'chat_images/$chatId/${DateTime.now().millisecondsSinceEpoch}_${user.uid}.$ext',
    );
    await ref.putData(bytes, SettableMetadata(contentType: mime));
    final url = await ref.getDownloadURL();

    await _addMessage(
      chatId: chatId,
      uid: user.uid,
      senderName: senderName,
      type: 'image',
      imageUrl: url,
      preview: '📷 Photo',
    );
    return true;
  }

  Future<void> _addMessage({
    required String chatId,
    required String uid,
    required String type,
    required String preview,
    String? senderName,
    String? text,
    String? imageUrl,
  }) async {
    final chat = _firestore.collection('chats').doc(chatId);
    await chat.collection('messages').add({
      'text': text,
      'imageUrl': imageUrl,
      'senderId': uid,
      'senderName': senderName,
      'type': type,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await chat.set({
      'lastMessage': preview,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
