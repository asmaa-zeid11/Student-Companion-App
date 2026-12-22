import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final String? text;
  final String? imageUrl;
  final String senderId;
  final String? senderName;
  final String type; // text أو image
  final DateTime? createdAt;

  ChatModel({
    required this.id,
    this.text,
    this.imageUrl,
    required this.senderId,
    this.senderName,
    required this.type,
    this.createdAt,
  });

  factory ChatModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatModel(
      id: doc.id,
      text: data['text'],
      imageUrl: data['imageUrl'],
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] as String?,
      type: data['type'] ?? 'text',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}