import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'screens/auth_gate.dart';

import 'data/app_data_repository.dart';
import 'firebase_options.dart';
import 'routes/app_routes.dart';
import 'services/notification_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';

/// Kunci navigator global untuk navigasi dari layanan notifikasi.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Referensi global ke instance singleton NotificationService.
final NotificationService notificationService = NotificationService.instance;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase terlebih dahulu sebelum layanan notifikasi apa pun.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Inisialisasi pengingat lokal dan layanan Firebase Cloud Messaging.
  await NotificationService.instance.initialize();
  await notificationService.init(navigatorKey);

  runApp(const OnTimeInApp());
}

class OnTimeInApp extends StatelessWidget {
  const OnTimeInApp({super.key, this.dataRepository, this.reminderService});

  final AppDataRepository? dataRepository;
  final TaskReminderService? reminderService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OnTimeIn',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        textTheme: const TextTheme(
          bodyMedium: AppTextStyles.body,
          titleMedium: AppTextStyles.title,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.canvas,
          elevation: 0,
        ),
      ),
      builder: (context, child) {
        final app = child ?? const SizedBox.shrink();
        if (!kIsWeb) return app;

        return ColoredBox(
          color: AppColors.canvas,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: app,
            ),
          ),
        );
      },
      home: AuthGate(
        dataRepository: dataRepository,
        reminderService: reminderService,
      ),
      onGenerateRoute: (settings) => AppRoutes.onGenerateRoute(
        settings,
        dataRepository: dataRepository,
        reminderService: reminderService,
      ),
      onUnknownRoute: AppRoutes.onUnknownRoute,
    );
  }
}
