import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task_model.dart';
import '../providers/tasks_provider.dart';

class TasksScreen extends StatefulWidget {
const TasksScreen({super.key});

@override
State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
@override
void initState() {
  super.initState();
  Future.microtask(() {
    if (!mounted) return;
    Provider.of<TasksProvider>(context, listen: false).loadTasks();
  });
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text('My Tasks'),
centerTitle: true,
),
body: Consumer<TasksProvider>(
builder: (context, provider, _) {
if (provider.isLoading) {
return const Center(child: CircularProgressIndicator());
}
if (provider.error != null) {
return Center(child: Text('Error: ${provider.error}'));
}
return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '${provider.completedCount} / ${provider.tasks.length} Completed',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilterChip(
                label: const Text('All'),
                selected: provider.filter == 'all',
                onSelected: (_) => provider.setFilter('all'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Pending'),
                selected: provider.filter == 'pending',
                onSelected: (_) => provider.setFilter('pending'),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Completed'),
                selected: provider.filter == 'completed',
                onSelected: (_) => provider.setFilter('completed'),
              ),
            ],
          ),
          Expanded(
            child: provider.filteredTasks.isEmpty
                ? const Center(child: Text('No tasks yet'))
                : ListView.builder(
                    itemCount: provider.filteredTasks.length,
                    itemBuilder: (context, index) {
                      final task = provider.filteredTasks[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: Checkbox(
                            value: task.isCompleted,
                            onChanged: (value) { if (value != null) { context.read<TasksProvider>().updateTask(task.copyWith(isCompleted: value)); } },
                          ),
                          title: Text(
                            task.title,
                            style: TextStyle(
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            '${task.deadline.day}/${task.deadline.month}/${task.deadline.year}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Color(0xFF6C63FF)),
                                onPressed: () => _showTaskDialog(context, task: task),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
                                onPressed: () => context.read<TasksProvider>().deleteTask(task.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  ),
  floatingActionButton: FloatingActionButton(
    onPressed: () => _showTaskDialog(context),
    child: const Icon(Icons.add),
  ),
);
}

void _showTaskDialog(BuildContext context, {TaskModel? task}) {
final titleController = TextEditingController(text: task?.title ?? '');
final subjectController = TextEditingController(text: task?.subject ?? '');
DateTime selectedDate = task?.deadline ?? DateTime.now();
showDialog(
  context: context,
  builder: (ctx) {
    return AlertDialog(
      title: Text(task == null ? 'Add Task' : 'Edit Task'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          TextField(
            controller: subjectController,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: ctx,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                selectedDate = picked;
              }
            },
            child: const Text('Pick Deadline'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (titleController.text.isEmpty) return;
            if (task == null) {
              context.read<TasksProvider>().addTask(
                title: titleController.text.trim(), subject: subjectController.text.trim(), deadline: selectedDate,
              );
            } else {
              context.read<TasksProvider>().updateTask(task.copyWith(
                title: titleController.text.trim(), subject: subjectController.text.trim(), deadline: selectedDate,
              ));
            }
            Navigator.pop(ctx);
          },
          child: const Text('Save'),
        ),
      ],
    );
  },
);
}
}