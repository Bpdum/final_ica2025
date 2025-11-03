import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/task_controller.dart';

class TaskHistoryScreen extends StatelessWidget {
  static const String id = 'task_history_screen';

  const TaskHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TaskController taskController = Get.find<TaskController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Home',
            onPressed: () => Get.toNamed('/home_screen'),
          ),
        ],
      ),
      body: Obx(() {
        final totalTasks = taskController.tasks.length;
        final completedTasks = taskController.tasks
            .where((task) => task.isComplete.value)
            .toList();
        final completedCount = completedTasks.length;

        if (totalTasks == 0) {
          return const Center(
            child: Text('No tasks available.'),
          );
        }

        final completionFraction = completedCount / totalTasks;
        final completionPercent = (completionFraction * 100).toStringAsFixed(1);

        return Column(
          children: [
            const SizedBox(height: 20),

            /// --- Compact Analytics Section ---
            Card(
              elevation: 3,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            value: completionFraction,
                            strokeWidth: 10,
                            backgroundColor: Colors.grey[300],
                            color: Colors.green,
                          ),
                        ),
                        Text(
                          '$completionPercent%',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Completed: $completedCount',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Total Tasks: $totalTasks',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// --- Analytics Button ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: () => Get.toNamed('/analytics'),
                icon: const Icon(Icons.analytics),
                label: const Text('Analytics'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: Colors.purple,
                  textStyle: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// --- Completed Task List ---
            Expanded(
              child: completedTasks.isEmpty
                  ? const Center(
                      child: Text(
                        'No completed tasks yet.',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: completedTasks.length,
                      itemBuilder: (context, index) {
                        final task = completedTasks[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: ListTile(
                            title: Text(task.name),
                            subtitle: Text(
                              '${task.description}\nAge: ${task.age}\nTown: ${task.town}\nVillage: ${task.village}\nReferral: ${task.referral}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            isThreeLine: true,
                            trailing:
                                const Icon(Icons.check, color: Colors.green),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }
}
