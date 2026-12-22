import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../models/chat_course.dart';
import '../services/course_catalog.dart';

typedef OpenCourseChat = void Function(BuildContext context, ChatCourse course);

/// Member 2 supplies onOpenChat when mounting this tab in the team navigator.
class CoursesChatListScreen extends StatefulWidget {
  const CoursesChatListScreen({
    super.key,
    required this.onOpenChat,
    this.loadCourses = loadChatCourses,
  });
  final OpenCourseChat onOpenChat;
  final CourseLoader loadCourses;

  @override
  State<CoursesChatListScreen> createState() => _CoursesChatListScreenState();
}

class _CoursesChatListScreenState extends State<CoursesChatListScreen> {
  late Future<List<ChatCourse>> _catalog = _read();

  Future<List<ChatCourse>> _read() async {
    final courses = await Future.sync(widget.loadCourses)
        .timeout(const Duration(seconds: 15));
    final byId = {
      for (final c in courses)
        if (c.name.trim().isNotEmpty) c.id: c,
    };
    return [
      for (final id in ChatCourse.ids)
        if (byId.containsKey(id)) byId[id]!,
    ];
  }

  void _refresh() => setState(() {
    _catalog = _read();
  });

  String _error(Object? e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'Course access was denied. Check your sign-in and the Firestore rules.';
    }
    if (e is TimeoutException) {
      return 'The request timed out. Check your connection and retry.';
    }
    return 'Could not load courses. Check your connection and retry.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffEEF2FF),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: FutureBuilder<List<ChatCourse>>(
              future: _catalog,
              builder: (context, snap) {
                final loading = snap.connectionState != ConnectionState.done;
                final items = snap.data ?? const <ChatCourse>[];
                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.school_outlined,
                          color: Color(0xff6C63FF),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Student Companion',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                              color: Color(0xff6C63FF),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh courses',
                          onPressed: loading ? null : _refresh,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _CourseHeader(),
                    const SizedBox(height: 22),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snap.hasError)
                      _Notice(message: _error(snap.error), retry: _refresh)
                    else if (items.isEmpty)
                      _Notice(
                        message: 'No courses are available yet.',
                        retry: _refresh,
                      )
                    else ...[
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'My courses',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xff142d3b),
                              ),
                            ),
                          ),
                          Text(
                            '${items.length} of ${ChatCourse.ids.length}',
                            style: const TextStyle(
                              color: Color(0xff536773),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final course in items)
                        _CourseRow(
                          key: ValueKey(course.id),
                          course: course,
                          onTap: () => widget.onOpenChat(context, course),
                        ),
                      if (items.length != ChatCourse.ids.length)
                        _Notice(
                          message: 'Some courses are missing a name or have not been added yet.',
                          retry: _refresh,
                        ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseHeader extends StatelessWidget {
  const _CourseHeader();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        colors: [Color(0xff6C63FF), Color(0xff6C63FF)],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 25),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Course chats',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.6,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Choose a course to open its group.',
                  style: TextStyle(
                    color: Color(0xffE0F2FE),
                    fontSize: 15,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (MediaQuery.sizeOf(context).width >= 380) ...[
            const SizedBox(width: 12),
            const SizedBox(
              width: 78,
              height: 78,
              child: Stack(
                children: [
                  Positioned(
                    top: 1,
                    left: 0,
                    child: Icon(
                      Icons.forum_rounded,
                      size: 66,
                      color: Color(0xff56CCF2),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 19,
                      backgroundColor: Color(0xffE0F2FE),
                      child: Icon(
                        Icons.school_rounded,
                        size: 23,
                        color: Color(0xff6C63FF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({super.key, required this.course, required this.onTap});
  final ChatCourse course;
  final VoidCallback onTap;
  static const styles = [
    (Color(0xffE0F2FE), Color(0xff6C63FF), Icons.phone_android_rounded),
    (Color(0xffEEF2FF), Color(0xff6C63FF), Icons.hub_outlined),
    (Color(0xffE0F2FE), Color(0xff6C63FF), Icons.bar_chart_rounded),
    (Color(0xffEEF2FF), Color(0xff6C63FF), Icons.cloud_outlined),
    (Color(0xffE0F2FE), Color(0xff6C63FF), Icons.functions_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    final index = ChatCourse.ids.indexOf(course.id);
    final (background, foreground, icon) = styles[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xffE0F2FE)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: foreground, size: 25),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    course.name,
                    textDirection:
                        RegExp(r'[\u0600-\u06ff]').hasMatch(course.name)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: Color(0xff142d3b),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xff56CCF2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 20),
    child: Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xff3a565f), fontSize: 16),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: retry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    ),
  );
}
