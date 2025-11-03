import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import '../controllers/task_controller.dart';
import '../models/task.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class TaskReminderScreen extends StatefulWidget {
  static const String id = 'task_reminder_screen';

  const TaskReminderScreen({super.key});

  @override
  _TaskReminderScreenState createState() => _TaskReminderScreenState();
}

class _TaskReminderScreenState extends State<TaskReminderScreen> {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _notificationsEnabled = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    tz.initializeTimeZones();
    _createNotificationChannel();
    _initializeNotifications();
    _loadUserPreferences();
  }

  Future<void> _initializeNotifications() async {
    const androidInit = AndroidInitializationSettings('app_icon');
    const initSettings = InitializationSettings(android: androidInit);

    await flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null && response.payload!.isNotEmpty) {
          _showPopup(response.payload!);
        }
      },
    );

    await _requestNotificationPermission();
  }

  Future<void> _requestNotificationPermission() async {
    if (kIsWeb) return;

    if (await Permission.notification.isDenied) {
      final status = await Permission.notification.request();
      if (!status.isGranted) {
        Get.snackbar(
          'Permission Denied',
          'Please enable notifications in settings.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }

    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  Future<void> _createNotificationChannel() async {
    const androidNotificationChannel = AndroidNotificationChannel(
      'task_reminders',
      'Task Reminders',
      description: 'Channel for task reminders',
      importance: Importance.max,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(androidNotificationChannel);
  }

  Future<void> _scheduleNotification(int id, Task task, TimeOfDay time) async {
    if (!_notificationsEnabled || _currentUserId == null) return;
    await _requestNotificationPermission();

    final now = DateTime.now();
    DateTime scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'task_reminders',
      'Task Reminders',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    final location = tz.getLocation('Africa/Maseru');
    final scheduledDateTime = tz.TZDateTime.from(scheduledDate, location);

    // ✅ Latest API requires androidScheduleMode
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      'Task Reminder: ${task.name}',
      'It is time to complete your task: ${task.name}',
      scheduledDateTime,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload:
          'Task: ${task.name}\nDescription: ${task.description}\nTown: ${task.town}\nVillage: ${task.village}\nReferral: ${task.referral}',
      matchDateTimeComponents: DateTimeComponents.time,
    );

    _schedulePopup(task, scheduledDateTime);

    Get.snackbar(
      'Reminder Set',
      'Reminder for "${task.name}" scheduled at ${time.format(context)}',
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  void _schedulePopup(Task task, tz.TZDateTime scheduledTime) {
    final now = tz.TZDateTime.now(tz.getLocation('Africa/Maseru'));
    final delay = scheduledTime.difference(now);

    if (delay.isNegative) return;

    Future.delayed(delay, () {
      if (mounted && _notificationsEnabled) {
        _showPopup('Reminder: It is time for task "${task.name}"!');
      }
    });
  }

  void _showPopup(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Task Reminder'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<TimeOfDay?> _selectTime(BuildContext context) async {
    return await showTimePicker(context: context, initialTime: TimeOfDay.now());
  }

  Future<void> _loadUserPreferences() async {
    String userId = await _getCurrentUserId();
    setState(() {
      _currentUserId = userId;
    });
    _loadNotificationPreferences(userId);
  }

  Future<String> _getCurrentUserId() async {
    return "userA"; // Replace with FirebaseAuth.currentUser?.uid if needed
  }

  Future<void> _loadNotificationPreferences(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled =
          prefs.getBool('notifications_enabled_$userId') ?? true;
    });
  }

  Future<void> _saveNotificationPreferences(bool enabled, String userId) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('notifications_enabled_$userId', enabled);
  }

  void _toggleNotifications(bool enabled) {
    setState(() {
      _notificationsEnabled = enabled;
    });
    if (_currentUserId != null) {
      _saveNotificationPreferences(enabled, _currentUserId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TaskController taskController = Get.put(TaskController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Notification Settings'),
                  content: SwitchListTile(
                    title: const Text('Enable Notifications'),
                    value: _notificationsEnabled,
                    onChanged: _toggleNotifications,
                  ),
                  actions: [
                    TextButton(
                      child: const Text('Close'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Obx(() {
        final tasks = taskController.tasks
            .where((task) => !task.isComplete.value)
            .toList();

        if (tasks.isEmpty) {
          return const Center(child: Text('No pending tasks.'));
        }

        return ListView.builder(
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return ListTile(
              title: Text(task.name),
              subtitle: Text(
                '${task.description}\nTown: ${task.town}\nVillage: ${task.village}\nReferral: ${task.referral}',
              ),
              isThreeLine: true,
              trailing: IconButton(
                icon: const Icon(Icons.notifications_active),
                onPressed: () async {
                  if (!_notificationsEnabled) {
                    Get.snackbar(
                      'Notifications Disabled',
                      'Please enable notifications first.',
                      backgroundColor: Colors.red,
                      colorText: Colors.white,
                    );
                    return;
                  }

                  final TimeOfDay? selectedTime = await _selectTime(context);
                  if (selectedTime != null) {
                    await _scheduleNotification(index, task, selectedTime);
                  }
                },
              ),
            );
          },
        );
      }),
    );
  }
}
