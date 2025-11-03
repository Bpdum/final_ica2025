import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../controllers/task_controller.dart';

class AdminAnalyticsScreen extends StatelessWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TaskController taskController = Get.find<TaskController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('super analysis'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () => Get.toNamed('/admin_dash'), // Navigate back to AdminDash
          ),
        ],
      ),
      body: Obx(() {
        if (taskController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final allTasks = taskController.tasks;
        if (allTasks.isEmpty) {
          return const Center(
            child: Text('No tasks to display', style: TextStyle(fontSize: 18)),
          );
        }

        // Compute statistics
        final now = DateTime.now();
        int overdueCount = 0;
        int dueTodayCount = 0;
        int upcomingCount = 0;
        int completedCount = 0;

        for (var task in allTasks) {
          if (task.isComplete.value) {
            completedCount++;
          } else {
            final due = task.dueDate;
            if (due.isBefore(DateTime(now.year, now.month, now.day))) {
              overdueCount++;
            } else if (due.year == now.year &&
                due.month == now.month &&
                due.day == now.day) {
              dueTodayCount++;
            } else {
              upcomingCount++;
            }
          }
        }

        final incompleteCount = allTasks.length - completedCount;

        Widget buildPieChart(int count, int total, Color color, String label) {
          if (total == 0) total = 1; // avoid division by zero
          return Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                height: 120,
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: count.toDouble(),
                        color: color,
                        title: '$count / $total',
                        radius: 40,
                        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      PieChartSectionData(
                        value: (total - count).toDouble(),
                        color: Colors.grey[300]!,
                        title: '',
                        radius: 40,
                      ),
                    ],
                    sectionsSpace: 2,
                    centerSpaceRadius: 22,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Overall Completion', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              buildPieChart(completedCount, allTasks.length, Colors.green, 'Completed Tasks'),
              buildPieChart(incompleteCount, allTasks.length, Colors.redAccent, 'Incomplete Tasks'),
              const Divider(height: 30, thickness: 2),
              const Text('Due Date Breakdown', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              buildPieChart(overdueCount, allTasks.length, Colors.red, 'Overdue'),
              buildPieChart(dueTodayCount, allTasks.length, Colors.orange, 'Due Today'),
              buildPieChart(upcomingCount, allTasks.length, Colors.blue, 'Upcoming'),
              const Divider(height: 30, thickness: 2),
              const SizedBox(height: 10),
              const Text('All Tasks', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: allTasks.length,
                itemBuilder: (context, index) {
                  final task = allTasks[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: ListTile(
                      title: Text(task.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Description: ${task.description}'),
                          Text('Age: ${task.age}, Town: ${task.town}, Village: ${task.village}'),
                          Text('Priority: ${task.priority}, Due: ${task.dueDateText}'),
                          Text('Status: ${task.status}'),
                          Text('Referral: ${task.referral}'),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      }),
    );
  }
}
