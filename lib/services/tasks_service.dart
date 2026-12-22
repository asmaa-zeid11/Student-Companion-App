import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/task_model.dart';

class TasksService {
  final _collection = FirebaseFirestore.instance.collection('tasks');
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  Stream<List<TaskModel>> getTasks() {
  return _collection
      .where('userId', isEqualTo: _uid)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => TaskModel.fromMap(doc.id, doc.data()))
          .toList());
}

  Future<void> addTask({
    required String title,
    required String subject,
    required DateTime deadline,
  }) async {
    await _collection.add({
      'title': title,
      'subject': subject,
      'deadline': Timestamp.fromDate(deadline),
      'isCompleted': false,
      'userId': _uid,
    });
  }

  Future<void> updateTask(TaskModel task) async {
    await _collection.doc(task.id).update({
      'title': task.title,
      'subject': task.subject,
      'deadline': Timestamp.fromDate(task.deadline),
      'isCompleted': task.isCompleted,
    });
  }

  Future<void> deleteTask(String id) async {
    await _collection.doc(id).delete();
  }
}