import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/lecture_model.dart';
import '../providers/schedule_provider.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<ScheduleProvider>();
    Future.microtask(provider.load);
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _addDialog() async {
    final course = TextEditingController();
    final room = TextEditingController();
    String day = LectureModel.days[1];
    TimeOfDay time = const TimeOfDay(hour: 9, minute: 0);
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add lecture'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: course,
                    decoration: const InputDecoration(labelText: 'Course name'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter the course name'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: day,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: [
                      for (final d in LectureModel.days)
                        DropdownMenuItem(value: d, child: Text(d)),
                    ],
                    onChanged: (v) => setLocal(() => day = v ?? day),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.access_time),
                    label: Text(time.format(ctx)),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: time,
                      );
                      if (picked != null) setLocal(() => time = picked);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: room,
                    decoration:
                        const InputDecoration(labelText: 'Room / Location'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter the room'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || !mounted) {
      course.dispose();
      room.dispose();
      return;
    }
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final provider = context.read<ScheduleProvider>();
    try {
      await provider.add(
        courseName: course.text.trim(),
        day: day,
        time: '$hh:$mm',
        location: room.text.trim(),
      );
    } on FirebaseException catch (e) {
      _toast(e.code == 'permission-denied'
          ? 'Not allowed. Publish the latest Firebase rules.'
          : 'Could not save the lecture.');
    } catch (_) {
      _toast('Could not save the lecture.');
    } finally {
      course.dispose();
      room.dispose();
    }
  }

  Future<void> _delete(LectureModel l) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete lecture?'),
        content: Text('${l.courseName} - ${l.day}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      await context.read<ScheduleProvider>().remove(l.id);
    } catch (_) {
      _toast('Could not delete the lecture.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ScheduleProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      appBar: AppBar(
        title: const Text('Schedule'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addDialog,
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: Builder(builder: (context) {
        if (p.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (p.error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(p.error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: p.load, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }
        if (p.lectures.isEmpty) {
          return const Center(
            child: Text('No lectures yet. Tap + to add one.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: p.lectures.length,
          itemBuilder: (context, i) {
            final l = p.lectures[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF56CCF2),
                  child: Text(
                    l.day.isEmpty ? '?' : l.day.substring(0, 2),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(l.courseName),
                subtitle: Text('${l.day} • ${l.timeLabel} • ${l.location}'),
                trailing: IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () => _delete(l),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
