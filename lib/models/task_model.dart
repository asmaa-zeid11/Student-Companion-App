import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String title;
  final String subject;
  final DateTime deadline;
  final bool isCompleted;
  final String userId;

  TaskModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.deadline,
    this.isCompleted = false,
    required this.userId,
  });

  factory TaskModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return TaskModel(
      id: id,
      title: map['title'] ?? '',
      subject: map['subject'] ?? '',
      deadline: (map['deadline'] as Timestamp).toDate(),
      isCompleted: map['isCompleted'] ?? false,
      userId: map['userId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'subject': subject,
      'deadline': Timestamp.fromDate(deadline),
      'isCompleted': isCompleted,
      'userId': userId,
    };
  }

  TaskModel copyWith({
    String? title,
    String? subject,
    DateTime? deadline,
    bool? isCompleted,
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      deadline: deadline ?? this.deadline,
      isCompleted: isCompleted ?? this.isCompleted,
      userId: userId,
    );
  }
}