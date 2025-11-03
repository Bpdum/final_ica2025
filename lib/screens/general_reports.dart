import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class AnalyticsPage1 extends StatefulWidget {
  const AnalyticsPage1({super.key});

  @override
  State<AnalyticsPage1> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage1> {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  int approved = 0;
  int pending = 0;
  int overdue = 0;
  int dueSoon = 0;
  int declined = 0;

  bool isLoading = true;
  String _selectedRange = 'All';
  int touchedIndex = -1;

  @override
  void initState() {
    super.initState();
    _fetchTaskStats();
  }

  Future<void> _fetchTaskStats() async {
    setState(() => isLoading = true);

    try {
      final now = DateTime.now();
      final snapshot = await _db.child('tasks').get();

      int approvedCount = 0;
      int pendingCount = 0;
      int overdueCount = 0;
      int dueSoonCount = 0;
      int declinedCount = 0;

      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);

        data.forEach((key, value) {
          final task = Map<String, dynamic>.from(value);
          final status = (task['status'] ?? '').toString().toLowerCase();
          final dueTimestamp = task['dueDate'];
          DateTime? dueDate;

          if (dueTimestamp != null) {
            if (dueTimestamp is int) {
              // Assuming timestamp in milliseconds
              dueDate = DateTime.fromMillisecondsSinceEpoch(dueTimestamp);
            } else if (dueTimestamp is String) {
              dueDate = DateTime.tryParse(dueTimestamp);
            }
          }

          // Filter by date range
          final createdAt = task['createdAt'];
          DateTime? createdDate;
          if (createdAt != null) {
            if (createdAt is int) {
              createdDate = DateTime.fromMillisecondsSinceEpoch(createdAt);
            }
            if (createdAt is String) createdDate = DateTime.tryParse(createdAt);
          }

          if (_selectedRange == '7 days' && createdDate != null) {
            if (createdDate.isBefore(now.subtract(const Duration(days: 7)))) {
              return;
            }
          } else if (_selectedRange == '30 days' && createdDate != null) {
            if (createdDate.isBefore(now.subtract(const Duration(days: 30)))) {
              return;
            }
          }

          switch (status) {
            case 'approved':
              approvedCount++;
              break;
            case 'pending':
              pendingCount++;
              break;
            case 'declined':
              declinedCount++;
              break;
            default:
              if (dueDate != null) {
                if (dueDate.isBefore(now)) {
                  overdueCount++;
                } else if (dueDate.difference(now).inDays <= 3) {
                  dueSoonCount++;
                }
              }
          }
        });
      }

      setState(() {
        approved = approvedCount;
        pending = pendingCount;
        overdue = overdueCount;
        dueSoon = dueSoonCount;
        declined = declinedCount;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching stats: $e');
      setState(() => isLoading = false);
    }
  }

  List<PieChartSectionData> _buildPieSections() {
    final sections = [
      {'title': 'Approved', 'value': approved, 'color': Colors.green},
      {'title': 'Pending', 'value': pending, 'color': Colors.orange},
      {'title': 'Overdue', 'value': overdue, 'color': Colors.redAccent},
      {'title': 'Due Soon', 'value': dueSoon, 'color': Colors.blue},
      {'title': 'Declined', 'value': declined, 'color': Colors.grey},
    ];

    if (sections.every((e) => e['value'] == 0)) {
      return [
        PieChartSectionData(
          color: Colors.grey,
          value: 1,
          title: 'No Data',
          radius: 60,
          titleStyle: const TextStyle(color: Colors.white, fontSize: 14),
        )
      ];
    }

    return List.generate(sections.length, (i) {
      final data = sections[i];
      final isTouched = i == touchedIndex;
      final double radius = isTouched ? 75 : 60;

      return PieChartSectionData(
        color: data['color'] as Color,
        value: (data['value'] as int).toDouble(),
        title: '${data['title']}\n${data['value']}',
        radius: radius,
        titleStyle: TextStyle(
          fontSize: isTouched ? 14 : 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  BarChartGroupData _buildBar(int x, int y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y.toDouble(),
          color: color,
          width: 18,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = approved + pending + overdue + dueSoon + declined;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Realtime Analytics'),
        backgroundColor: Colors.green,
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchTaskStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Filter
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Filter: ',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        DropdownButton<String>(
                          value: _selectedRange,
                          items: const [
                            DropdownMenuItem(
                                value: '7 days', child: Text('Last 7 Days')),
                            DropdownMenuItem(
                                value: '30 days', child: Text('Last 30 Days')),
                            DropdownMenuItem(value: 'All', child: Text('All')),
                          ],
                          onChanged: (val) {
                            setState(() => _selectedRange = val!);
                            _fetchTaskStats();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Task Summary ($total Total)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    // Pie chart
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            const Text('Task Distribution',
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 250,
                              child: PieChart(
                                PieChartData(
                                  sections: _buildPieSections(),
                                  sectionsSpace: 3,
                                  centerSpaceRadius: 50,
                                  pieTouchData: PieTouchData(
                                    touchCallback: (event, response) {
                                      setState(() {
                                        if (!event
                                                .isInterestedForInteractions ||
                                            response?.touchedSection == null) {
                                          touchedIndex = -1;
                                          return;
                                        }
                                        touchedIndex = response!.touchedSection!
                                            .touchedSectionIndex;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    // Bar chart
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            const Text('Task Status Comparison',
                                style: TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 200,
                              child: BarChart(
                                BarChartData(
                                  barGroups: [
                                    _buildBar(0, approved, Colors.green),
                                    _buildBar(1, pending, Colors.orange),
                                    _buildBar(2, overdue, Colors.redAccent),
                                    _buildBar(3, dueSoon, Colors.blue),
                                    _buildBar(4, declined, Colors.grey),
                                  ],
                                  borderData: FlBorderData(show: false),
                                  titlesData: FlTitlesData(
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, _) {
                                          switch (value.toInt()) {
                                            case 0:
                                              return const Text('Approved');
                                            case 1:
                                              return const Text('Pending');
                                            case 2:
                                              return const Text('Overdue');
                                            case 3:
                                              return const Text('Due Soon');
                                            case 4:
                                              return const Text('Declined');
                                          }
                                          return const Text('');
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
