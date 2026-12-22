import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/lecture_model.dart';

class ScheduleService {
  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('lectures');

  Stream<List<LectureModel>> streamLectures(String uid) {
    return _col
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((s) => s.docs.map(LectureModel.fromDoc).toList());
  }

  Future<void> addLecture({
    required String uid,
    required String courseName,
    required String day,
    required String time,
    required String location,
  }) async {
    final doc = _col.doc();
    await doc.set(LectureModel(
      id: doc.id,
      userId: uid,
      courseName: courseName,
      day: day,
      time: time,
      location: location,
    ).toMap());
  }

  Future<void> deleteLecture(String id) => _col.doc(id).delete();
}
