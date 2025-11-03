import 'dart:math';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/task.dart';

class TaskController extends GetxController {
  final RxList<Task> tasks = <Task>[].obs;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchTasks();
  }

  /// Fetch all tasks for the current user
  Future<void> fetchTasks() async {
    try {
      isLoading(true);
      final User? user = _auth.currentUser;
      if (user != null) {
        final tasksRef = _database.child('tasks').child(user.uid);
        tasksRef.onValue.listen((event) {
          tasks.clear();
          final snapshotValue = event.snapshot.value;
          if (snapshotValue is Map) {
            snapshotValue.forEach((key, value) {
              if (value is Map) {
                final task = Task.fromMap(
                  key.toString(),
                  Map<String, dynamic>.from(value),
                );
                tasks.add(task);
              }
            });
          } else if (snapshotValue is List) {
            for (int i = 0; i < snapshotValue.length; i++) {
              final value = snapshotValue[i];
              if (value is Map) {
                final task = Task.fromMap(
                  i.toString(),
                  Map<String, dynamic>.from(value),
                );
                tasks.add(task);
              }
            }
          } else {
            print('Unexpected data format: ${snapshotValue.runtimeType}');
          }
        });
      }
    } catch (e) {
      print('Error fetching tasks: $e');
    } finally {
      isLoading(false);
    }
  }

  /// Generate 8-character referral code
  String _generateReferral(String name) {
    const chars = '0123456789';
    final rand = Random();
    final suffix = List.generate(
      8 - name.length.clamp(0, 8),
      (_) => chars[rand.nextInt(chars.length)],
    ).join();
    return name.length >= 8 ? name.substring(0, 8) : name + suffix;
  }

  /// Add a new task
  Future<void> addTask(Task task) async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        if (task.name.isEmpty || task.description.isEmpty) {
          Get.snackbar(
              'Invalid Input', 'Task name and description cannot be empty');
          return;
        }

        final tasksRef = _database.child('tasks').child(user.uid);

        // Generate referral before creating the new Task object
        final taskReferral = task.referral.isEmpty
            ? _generateReferral(task.name)
            : task.referral;

        final newTask = Task(
          userId: user.uid,
          name: task.name,
          description: task.description,
          age: task.age,
          town: task.town,
          village: task.village,
          dueDate: task.dueDate,
          priority: task.priority,
          isComplete: task.isComplete.value,
          status: task.status.isEmpty ? 'Not Completed' : task.status,
          referral: taskReferral,
          imageUrl: task.imageUrl, // ✅ include image URL
        );

        await tasksRef.child(newTask.referral).set(newTask.toJson());
        tasks.add(newTask);
      }
    } catch (e) {
      print('Error adding task: $e');
    }
  }

  /// Update an existing task
  Future<void> updateTask(
    String referral,
    String name,
    String description,
    String priority,
    DateTime dueDate, {
    int? age,
    String? town,
    String? village,
    String? status,
    String? imageUrl, // ✅ new optional param
  }) async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        if (name.isEmpty || description.isEmpty) {
          Get.snackbar(
              'Invalid Input', 'Task name and description cannot be empty');
          return;
        }

        final taskRef =
            _database.child('tasks').child(user.uid).child(referral);
        final index = tasks.indexWhere((t) => t.referral == referral);
        final isComplete = index != -1 ? tasks[index].isComplete.value : false;

        final updatedTask = Task(
          userId: user.uid,
          name: name,
          description: description,
          age: age ?? 0,
          town: town ?? '',
          village: village ?? '',
          dueDate: dueDate,
          priority: priority,
          isComplete: isComplete,
          status: status ?? 'Not Completed',
          referral: referral,
          imageUrl: imageUrl ?? (index != -1 ? tasks[index].imageUrl : null),
        );

        await taskRef.update(updatedTask.toJson());

        if (index != -1) tasks[index] = updatedTask;
      }
    } catch (e) {
      print('Error updating task: $e');
    }
  }

  /// Delete a task
  Future<void> deleteTask(Task task) async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        final taskRef =
            _database.child('tasks').child(user.uid).child(task.referral);
        await taskRef.remove();
        tasks.remove(task);
      }
    } catch (e) {
      print('Error deleting task: $e');
    }
  }

  /// Toggle completion and status
  Future<void> toggleTaskComplete(Task task) async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        final taskRef =
            _database.child('tasks').child(user.uid).child(task.referral);

        final newStatus = !task.isComplete.value;
        task.isComplete.value = newStatus;

        final updatedStatus = newStatus ? 'Completed' : 'Not Completed';
        task.status = updatedStatus;

        await taskRef.update({
          'isComplete': newStatus,
          'status': updatedStatus,
        });
        tasks.refresh();
      }
    } catch (e) {
      print('Error toggling task completion: $e');
    }
  }

  /// Check for duplicate tasks
  bool isDuplicateTask(
      String name, String description, String priority, DateTime dueDate) {
    return tasks.any((task) =>
        task.name == name &&
        task.description == description &&
        task.priority == priority &&
        task.dueDate == dueDate);
  }
}
