import 'package:flutter/material.dart';

import '../data/app_data_repository.dart';
import '../models/task.dart';
import '../screens/add_task_screen.dart';
import '../screens/catatan_form_screen.dart';
import '../screens/detail_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/not_found_screen.dart';
import '../services/notification_service.dart';

class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String home = '/home';
  static const String addTask = '/add-task';
  static const String allTasks = '/all-tasks';
  static const String detail = '/detail';
  static const String catatanForm = '/catatan-form';

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    AppDataRepository? dataRepository,
    TaskReminderService? reminderService,
  }) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case home:
        return MaterialPageRoute<void>(
          builder: (_) => HomeScreen(
            dataRepository: dataRepository,
            reminderService: reminderService,
          ),
          settings: settings,
        );

      case addTask:
        return MaterialPageRoute<dynamic>(
          builder: (_) => const AddTaskScreen(),
          settings: settings,
        );

      case detail:
        final args = settings.arguments;

        if (args is Task) {
          return MaterialPageRoute<Task>(
            builder: (_) => DetailScreen(task: args),
            settings: settings,
          );
        }
        return null;

      case catatanForm:
        return MaterialPageRoute<String>(
          builder: (_) => CatatanFormScreen(
            initialNote: settings.arguments as String? ?? '',
          ),
          settings: settings,
        );

      default:
        return null;
    }
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => NotFoundScreen(routeName: settings.name),
      settings: settings,
    );
  }
}
