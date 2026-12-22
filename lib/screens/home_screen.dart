import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/tasks_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final schedule = context.read<ScheduleProvider>();
    final tasks = context.read<TasksProvider>();
    Future.microtask(() {
      schedule.load();
      tasks.loadTasks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().user?.name;
    final schedule = context.watch<ScheduleProvider>();
    final tasks = context.watch<TasksProvider>();
    final today = schedule.today;
    final next = schedule.next;
    final pending = tasks.tasks.where((t) => !t.isCompleted).length;

    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      appBar: AppBar(
        title: const Text('Home'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.waving_hand, color: Color(0xFF6C63FF)),
              title: Text(
                name == null || name.isEmpty
                    ? 'Welcome back'
                    : 'Welcome back, $name',
              ),
              subtitle: Text(ScheduleProvider.todayName),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule, color: Color(0xFF56CCF2)),
              title: const Text('Next Lecture'),
              subtitle: Text(
                next == null
                    ? 'No lectures in your schedule yet'
                    : '${next.courseName} • ${next.day} • ${next.timeLabel} • ${next.location}',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.today, color: Color(0xFF6C63FF)),
                      SizedBox(width: 8),
                      Text(
                        "Today's lectures",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (schedule.isLoading)
                    const LinearProgressIndicator()
                  else if (today.isEmpty)
                    const Text('No lectures today.')
                  else
                    for (final l in today)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          '${l.timeLabel} • ${l.courseName} • ${l.location}',
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.checklist, color: Color(0xFF6C63FF)),
              title: const Text('Tasks'),
              subtitle: Text(
                pending == 0
                    ? 'Nothing pending'
                    : '$pending task${pending == 1 ? '' : 's'} pending',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
