import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';

import '../controllers/task_controller.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TaskController taskController = Get.find<TaskController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () => Get.toNamed('/home_screen'),
          ),
        ],
      ),
      body: Obx(() {
        if (taskController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final now = DateTime.now();
        int overdueCount = 0;
        int dueTodayCount = 0;
        int upcomingCount = 0;

        final allTasks = taskController.tasks;
        final incompleteTasks =
            allTasks.where((t) => !t.isComplete.value).toList();
        final completedTasks =
            allTasks.where((t) => t.isComplete.value).toList();

        for (var task in incompleteTasks) {
          final dueDate = task.dueDate;
          if (dueDate.isBefore(DateTime(now.year, now.month, now.day))) {
            overdueCount++;
          } else if (dueDate.year == now.year &&
              dueDate.month == now.month &&
              dueDate.day == now.day) {
            dueTodayCount++;
          } else {
            upcomingCount++;
          }
        }

        final totalTasks = allTasks.length;
        if (totalTasks == 0) {
          return const Center(
            child: Text(
              'No tasks to display',
              style: TextStyle(fontSize: 18),
            ),
          );
        }

        Widget buildPieChart(int count, int total, Color color, String label) {
          return Column(
            children: [
              Text(
                label,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 130,
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: count.toDouble(),
                        color: color,
                        title: '$count / $total',
                        radius: 40,
                        titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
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
              const SizedBox(height: 20),
            ],
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ✅ Overall Completion Analytics
              const Text(
                'Overall Task Completion',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              buildPieChart(
                completedTasks.length,
                totalTasks,
                Colors.green,
                'Completed Tasks',
              ),
              buildPieChart(
                incompleteTasks.length,
                totalTasks,
                Colors.redAccent,
                'Incomplete Tasks',
              ),
              const Divider(height: 30, thickness: 2),
              const Text(
                'Due Date Breakdown',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              buildPieChart(overdueCount, totalTasks, Colors.red, 'Overdue'),
              buildPieChart(
                  dueTodayCount, totalTasks, Colors.orange, 'Due Today'),
              buildPieChart(upcomingCount, totalTasks, Colors.blue, 'Upcoming'),
            ],
          ),
        );
      }),
    );
  }
}
