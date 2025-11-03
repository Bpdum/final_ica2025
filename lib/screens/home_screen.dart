import 'package:finalica2025/screens/supervisor.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../controllers/task_controller.dart';
import '../models/task.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TaskController taskController = Get.put(TaskController());
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ignore: unused_field
  final TextEditingController _descriptionController = TextEditingController();

  final RxString _searchText = ''.obs;
  final RxString _selectedFilterPriority = 'All'.obs;

  // Image upload state

  final Set<String> _shownStatusTasks = {};

  @override
  void initState() {
    super.initState();
    ever(taskController.tasks, (_) => _showTaskStatusPopupQueue());
  }

  void _showTaskStatusPopupQueue() async {
    final statusTasks = taskController.tasks.where((task) {
      return (task.status.toLowerCase() == 'approved' ||
              task.status.toLowerCase() == 'declined') &&
          !_shownStatusTasks.contains(task.referral);
    }).toList();

    for (var task in statusTasks) {
      _shownStatusTasks.add(task.referral);
      await Future.delayed(Duration.zero);
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => AlertDialog(
          title: const Text('Task Status Update'),
          content: Text('Your task "${task.name}" is ${task.status}.'),
        ),
      );

      await Future.delayed(const Duration(seconds: 3));
      if (mounted && Navigator.canPop(context)) Navigator.of(context).pop();
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Task Manager"),
        actions: [
          IconButton(
            icon: const Icon(Icons.alarm),
            tooltip: 'Reminders',
            onPressed: () => Get.toNamed('/task_reminder_screen'),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'History',
            onPressed: () => Get.toNamed('/task_history_screen'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await _auth.signOut();
              Get.offAllNamed('/loginScreen');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterDropdown(),
          Expanded(
            child: Obx(() {
              if (taskController.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              final filteredTasks = taskController.tasks.where((task) {
                return (task.name.toLowerCase().contains(
                          _searchText.value.toLowerCase(),
                        ) ||
                        task.description.toLowerCase().contains(
                          _searchText.value.toLowerCase(),
                        )) &&
                    (_selectedFilterPriority.value == 'All' ||
                        task.priority == _selectedFilterPriority.value);
              }).toList();

              return ListView.builder(
                itemCount: filteredTasks.length,
                itemBuilder: (context, index) {
                  final task = filteredTasks[index];
                  return TaskTile(
                    task: task,
                    onDelete: () => taskController.deleteTask(task),
                    onEdit: () => _editTask(context, task),
                    onApprove: () {},
                    onDecline: () {},
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTaskDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSearchBar() => Padding(
    padding: const EdgeInsets.all(8.0),
    child: TextField(
      onChanged: (value) => _searchText.value = value,
      decoration: InputDecoration(
        hintText: 'Search by Name or Description',
        prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
      ),
    ),
  );

  Widget _buildFilterDropdown() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    child: Row(
      children: [
        const Text('Filter by Priority:'),
        const SizedBox(width: 10.0),
        Obx(
          () => DropdownButton<String>(
            value: _selectedFilterPriority.value,
            onChanged: (String? newValue) =>
                _selectedFilterPriority.value = newValue!,
            items: <String>[
              'All',
              'Low',
              'Medium',
              'High',
            ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          ),
        ),
      ],
    ),
  );

  // --- ADD & EDIT TASK METHODS remain unchanged (same as your version) ---
  void _showAddTaskDialog(BuildContext context) {
    /* ... same code ... */
  }

  void _editTask(BuildContext context, Task task) {
    /* ... same code ... */
  }
}
