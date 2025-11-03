import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/task.dart';

class Supervisor extends StatelessWidget {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final RxString _searchText = ''.obs;
  final RxString _selectedFilterPriority = 'All'.obs;

  Supervisor({super.key});

  // 🕒 Format due date label
  String _formatDueDate(DateTime dueDate) {
    final now = DateTime.now();
    final difference = dueDate.difference(now).inDays;
    if (difference < 0) return 'Overdue';
    if (difference == 0) return 'Today';
    if (difference == 1) return 'Tomorrow';
    return 'Due in $difference days';
  }

  // 🎨 Get due date color
  Color _getDueDateColor(DateTime dueDate) {
    final differenceHours = dueDate.difference(DateTime.now()).inHours;
    if (differenceHours < 0) return Colors.red;
    if (differenceHours <= 24) return Colors.orange;
    return Colors.blue;
  }

  // 🧾 Generate PDF report for all tasks
  Future<void> _generatePdf(List<Task> tasks) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) => [
          pw.Center(
            child: pw.Text(
              'Supervisor Task Report',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 20),
          ...tasks.map((task) {
            final color = _getDueDateColor(task.dueDate);
            PdfColor pdfColor = PdfColors.black;
            if (color == Colors.red) {
              pdfColor = PdfColors.red;
            } else if (color == Colors.orange) {
              pdfColor = PdfColors.orange;
            } else if (color == Colors.blue) {
              pdfColor = PdfColors.blue;
            }

            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Name: ${task.name}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: pdfColor,
                    ),
                  ),
                  pw.Text(
                    'Description: ${task.description}',
                    style: pw.TextStyle(color: pdfColor),
                  ),
                  pw.Text('Age: ${task.age}'),
                  pw.Text('Town: ${task.town}'),
                  pw.Text('Village: ${task.village}'),
                  pw.Text('Priority: ${task.priority}'),
                  pw.Text('Due: ${_formatDueDate(task.dueDate)}'),
                  pw.Text(
                    'Status: ${task.status}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: pdfColor,
                    ),
                  ),
                  pw.Text('Referral: ${task.referral}'),
                  pw.Text('User ID: ${task.userId}'),
                ],
              ),
            );
          }),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final DatabaseReference taskRef = FirebaseDatabase.instance.ref('tasks');

    return Scaffold(
      appBar: AppBar(
        title: const Text("Supervisor Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Generate PDF Report',
            onPressed: () async {
              final snapshot = await taskRef.get();
              if (!snapshot.exists) return;

              final tasks = _parseAllTasks(snapshot.value);
              _generatePdf(tasks);
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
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
            child: StreamBuilder<DatabaseEvent>(
              stream: taskRef.onValue,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData ||
                    snapshot.data!.snapshot.value == null) {
                  return const Center(child: Text("No tasks found."));
                }

                final tasks = _parseAllTasks(snapshot.data!.snapshot.value)
                    .where((task) {
                      return (task.name.toLowerCase().contains(
                                _searchText.value.toLowerCase(),
                              ) ||
                              task.description.toLowerCase().contains(
                                _searchText.value.toLowerCase(),
                              )) &&
                          (_selectedFilterPriority.value == 'All' ||
                              task.priority == _selectedFilterPriority.value);
                    })
                    .toList();

                return ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) => TaskTile(
                    task: tasks[index],
                    onApprove: () =>
                        _updateTaskStatus(taskRef, tasks[index], 'Approved'),
                    onDecline: () =>
                        _updateTaskStatus(taskRef, tasks[index], 'Declined'),
                    onDelete: () => _deleteTask(taskRef, tasks[index]),
                    onEdit: () {},
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Parse all tasks (supports nested structure)
  List<Task> _parseAllTasks(dynamic data) {
    final List<Task> allTasks = [];
    if (data is Map) {
      data.forEach((userId, userTasks) {
        if (userTasks is Map) {
          userTasks.forEach((taskKey, taskData) {
            if (taskData is Map) {
              allTasks.add(
                Task.fromMap(
                  taskKey.toString(),
                  Map<String, dynamic>.from(taskData),
                ),
              );
            }
          });
        }
      });
    }
    return allTasks;
  }

  // ✅ Update task status in Firebase
  Future<void> _updateTaskStatus(
    DatabaseReference ref,
    Task task,
    String status,
  ) async {
    try {
      await ref.child(task.userId).child(task.referral).update({
        'status': status,
      });
      Get.snackbar("Success", "Task marked as $status");
    } catch (e) {
      Get.snackbar("Error", "Failed to update task: $e");
    }
  }

  // ✅ Delete a task
  Future<void> _deleteTask(DatabaseReference ref, Task task) async {
    try {
      await ref.child(task.userId).child(task.referral).remove();
      Get.snackbar("Deleted", "Task removed successfully");
    } catch (e) {
      Get.snackbar("Error", "Failed to delete task: $e");
    }
  }

  // 🔍 Search Bar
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

  // ⚙️ Filter Dropdown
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
}

class TaskTile extends StatelessWidget {
  final Task task;
  final VoidCallback onApprove;
  final VoidCallback onDecline;
  final VoidCallback onDelete;

  const TaskTile({
    super.key,
    required this.task,
    required this.onApprove,
    required this.onDecline,
    required this.onDelete,
    required void Function() onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final differenceDays = task.dueDate.difference(DateTime.now()).inDays;
    final differenceHours = task.dueDate.difference(DateTime.now()).inHours;

    final formattedDueDate = differenceDays < 0
        ? 'Overdue'
        : differenceDays == 0
        ? 'Today'
        : differenceDays == 1
        ? 'Tomorrow'
        : 'Due in $differenceDays days';

    final cardColor = differenceHours < 0
        ? Colors.red.withOpacity(0.15)
        : differenceHours <= 24
        ? Colors.orange.withOpacity(0.15)
        : Colors.blue.withOpacity(0.15);

    return Card(
      color: cardColor,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        title: Text(
          task.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Due: $formattedDueDate • Priority: ${task.priority} • Status: ${task.status}',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Description: ${task.description}'),
                Text('Town: ${task.town}, Village: ${task.village}'),
                Text('Age: ${task.age}'),
                Text('Referral: ${task.referral}'),
                Text('User ID: ${task.userId}'),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check, color: Colors.white),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      label: const Text('Approve'),
                      onPressed: onApprove,
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.close, color: Colors.white),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      label: const Text('Decline'),
                      onPressed: onDecline,
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.delete, color: Colors.white),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                      ),
                      label: const Text('Delete'),
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
