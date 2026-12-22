import 'package:cloud_firestore/cloud_firestore.dart';

class LectureModel {
  final String id;
  final String userId;
  final String courseName;
  final String day; // e.g. Sunday
  final String time; // 24h "HH:mm"
  final String location;

  const LectureModel({
    required this.id,
    required this.userId,
    required this.courseName,
    required this.day,
    required this.time,
    required this.location,
  });

  static const days = [
    'Saturday',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
  ];

  int get dayIndex => days.indexOf(day);

  /// "14:30" -> "2:30 PM"
  String get timeLabel {
    final parts = time.split(':');
    final h = int.tryParse(parts.first) ?? 0;
    final m = parts.length > 1 ? parts[1] : '00';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:$m ${h >= 12 ? 'PM' : 'AM'}';
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'courseName': courseName,
        'day': day,
        'time': time,
        'location': location,
      };

  factory LectureModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return LectureModel(
      id: doc.id,
      userId: d['userId'] as String? ?? '',
      courseName: d['courseName'] as String? ?? '',
      day: d['day'] as String? ?? '',
      time: d['time'] as String? ?? '00:00',
      location: d['location'] as String? ?? '',
    );
  }
}
