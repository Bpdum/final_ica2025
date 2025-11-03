import 'package:finalica2025/controllers/task_controller.dart';
import 'package:finalica2025/firebase_options.dart';
import 'package:finalica2025/screens/analytics.dart';
import 'package:finalica2025/screens/display.dart';
import 'package:finalica2025/screens/forgot_password_screen.dart';
import 'package:finalica2025/screens/general_reports.dart';
import 'package:finalica2025/screens/home_screen.dart';
import 'package:finalica2025/screens/login_screen.dart';
import 'package:finalica2025/screens/supervisor.dart';
import 'package:finalica2025/screens/task_history_screen.dart';
import 'package:finalica2025/screens/task_reminder_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/src/root/get_material_app.dart';
import 'package:timezone/data/latest.dart' as tz;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase properly for web & mobile
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  tz.initializeTimeZones();

  // Initialize TaskController globally
  Get.put(TaskController(), permanent: true);
  Get.put(LoginController(), permanent: true);
  Get.put(LoginController()); // ✅ register the controller globally

  runApp(const TaskManagerApp());
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Task Manager App',
      theme: ThemeData(primarySwatch: Colors.purple),
      initialRoute: '/loginScreen',
      getPages: [
        GetPage(name: '/home_screen', page: () => HomeScreen()),
        GetPage(
          name: '/task_history_screen',
          page: () => const TaskHistoryScreen(),
        ),
        GetPage(
          name: '/task_reminder_screen',
          page: () => const TaskReminderScreen(),
        ),
        GetPage(name: '/analytics', page: () => const AnalyticsScreen()),
        GetPage(
          name: '/loginScreen',
          page: () => const LoginScreen(),
        ), // ✅ fixed

        GetPage(
          name: '/forgotPasswordScreen',
          page: () => ForgotPasswordScreen(),
        ),
        GetPage(name: '/display', page: () => AllUsersPage()),
        GetPage(name: '/supervisor', page: () => Supervisor()),
        GetPage(name: '/AnalyticsPage1', page: () => const AnalyticsPage1()),
        GetPage(name: '/login', page: () => const LoginScreen()),
      ],
      debugShowCheckedModeBanner: false,
    );
  }
}
