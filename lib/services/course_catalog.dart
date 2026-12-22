import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat_course.dart';

typedef CourseLoader = Future<List<ChatCourse>> Function();

/// Read exactly the five agreed documents. No listing or client writes.
Future<List<ChatCourse>> loadChatCourses() async {
  final collection = FirebaseFirestore.instance.collection('courses');
  final docs = await Future.wait(
    ChatCourse.ids.map(
      (id) => collection.doc(id).get(const GetOptions(source: Source.server)),
    ),
    eagerError: true,
  );
  return docs
      .map((doc) => ChatCourse.fromDocument(doc.id, doc.data()))
      .whereType<ChatCourse>()
      .toList(growable: false);
}
