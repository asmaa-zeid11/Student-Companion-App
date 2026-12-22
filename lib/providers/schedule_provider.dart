import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/foundation.dart';

import '../models/lecture_model.dart';
import '../services/schedule_service.dart';

class ScheduleProvider with ChangeNotifier {
  final _service = ScheduleService();

  List<LectureModel> lectures = [];
  bool isLoading = false;
  String? error;

  StreamSubscription<List<LectureModel>>? _sub;
  String? _uid;

  /// Safe to call many times; only resubscribes when the user changes.
  void load() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == _uid && _sub != null) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    if (uid == null) {
      lectures = [];
      notifyListeners();
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    _sub = _service.streamLectures(uid).listen(
      (data) {
        data.sort((a, b) {
          final byDay = a.dayIndex.compareTo(b.dayIndex);
          return byDay != 0 ? byDay : a.time.compareTo(b.time);
        });
        lectures = data;
        isLoading = false;
        error = null;
        notifyListeners();
      },
      onError: (_) {
        error = 'Could not load your schedule. Check your connection and the Firebase rules.';
        isLoading = false;
        notifyListeners();
      },
    );
  }

  static String get todayName =>
      const [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ][DateTime.now().weekday - 1];

  List<LectureModel> get today =>
      lectures.where((l) => l.day == todayName).toList();

  /// First lecture still ahead of us this week (today later, or a later day).
  LectureModel? get next {
    if (lectures.isEmpty) return null;
    final now = DateTime.now();
    final nowLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final todayIdx = LectureModel.days.indexOf(todayName);
    for (final l in lectures) {
      if (l.dayIndex > todayIdx ||
          (l.dayIndex == todayIdx && l.time.compareTo(nowLabel) >= 0)) {
        return l;
      }
    }
    return lectures.first; // wraps to next week
  }

  Future<void> add({
    required String courseName,
    required String day,
    required String time,
    required String location,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _service.addLecture(
      uid: uid,
      courseName: courseName,
      day: day,
      time: time,
      location: location,
    );
  }

  Future<void> remove(String id) => _service.deleteLecture(id);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
