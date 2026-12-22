/// The document ID is the shared room ID, even if a course is renamed.
class ChatCourse {
  static const ids = [
    'course_01',
    'course_02',
    'course_03',
    'course_04',
    'course_05',
  ];
  final String id;
  final String name;
  const ChatCourse({required this.id, required this.name});

  static ChatCourse? fromDocument(String id, Map<String, dynamic>? data) {
    final value = data?['name'];
    if (!ids.contains(id) || value is! String || value.trim().isEmpty) {
      return null;
    }
    return ChatCourse(id: id, name: value.trim());
  }
}
