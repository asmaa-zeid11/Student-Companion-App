import 'package:flutter/material.dart';
import 'courses_chat_list_screen.dart';
import 'group_chat_screen.dart';
import 'home_screen.dart';
import 'materials_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';
import 'tasks_screen.dart';
import 'books_search_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const ScheduleScreen(),
      CoursesChatListScreen(
        onOpenChat: (ctx, course) {
          Navigator.push(
            ctx,
            MaterialPageRoute(
              builder: (_) => GroupChatScreen(
                courseId: course.id,
                courseName: course.name,
              ),
            ),
          );
        },
      ),
      const MaterialsScreen(),
      const ProfileScreen(),
      const TasksScreen(),
      const BooksSearchScreen(),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF6C63FF),
        unselectedItemColor: const Color(0xFF56CCF2),
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Schedule'),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.folder), label: 'Materials'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline), label: 'Tasks'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Books'),
        ],
      ),
    );
  }
}