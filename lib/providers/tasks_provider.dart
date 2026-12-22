import 'dart:async';
import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/tasks_service.dart';

class TasksProvider with ChangeNotifier {
final _service = TasksService();

List<TaskModel> tasks = [];
bool isLoading = false;
String? error;
String filter = 'all';

StreamSubscription<List<TaskModel>>? _tasksSubscription;

List<TaskModel> get filteredTasks {
if (filter == 'completed') {
return tasks.where((t) => t.isCompleted).toList();
}
if (filter == 'pending') {
return tasks.where((t) => !t.isCompleted).toList();
}
return tasks;
}

int get completedCount =>
tasks.where((t) => t.isCompleted).length;

void setFilter(String newFilter) {
filter = newFilter;
notifyListeners();
}

void loadTasks() {
isLoading = true;
error = null;
notifyListeners();


_tasksSubscription?.cancel();

_tasksSubscription = _service.getTasks().listen(
  (data) {
    tasks = data;
    isLoading = false;
    error = null;
    notifyListeners();
  },
  onError: (e) {
    error = e.toString();
    isLoading = false;
    notifyListeners();
  },
);
}

Future<void> addTask({
required String title,
required String subject,
required DateTime deadline,
}) async {
try {
isLoading = true;
error = null;
notifyListeners();



  await _service.addTask(
    title: title,
    subject: subject,
    deadline: deadline,
  );
} catch (e) {
  error = e.toString();
} finally {
  isLoading = false;
  notifyListeners();
}
}


Future<void> updateTask(TaskModel task) async {
  try { await _service.updateTask(task); } catch (e) { error = e.toString(); notifyListeners(); }
}

Future<void> deleteTask(String id) async {
  try { await _service.deleteTask(id); } catch (e) { error = e.toString(); notifyListeners(); }
}

@override
void dispose() {
_tasksSubscription?.cancel();
super.dispose();
}
}