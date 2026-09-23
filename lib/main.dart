import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/models/task_model.dart';
import 'data/models/note_model.dart';
import 'data/models/calendar_event_model.dart';
import 'data/models/category_model.dart';
import 'data/services/storage_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/note_image_service.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Register Hive Adapters
  Hive.registerAdapter(TaskModelAdapter());
  Hive.registerAdapter(NoteModelAdapter());
  Hive.registerAdapter(CalendarEventModelAdapter());
  Hive.registerAdapter(CategoryModelAdapter());

  // Initialize Storage Service
  final storageService = StorageService();
  await storageService.init();
  Get.put(storageService);

  // Initialize Note Image Storage
  await NoteImageService.init();

  // Initialize Notification Service
  final notificationService = NotificationService();
  await notificationService.init();
  Get.put(notificationService);

  // Reschedule notifications (handles reboot persistence)
  await notificationService.rescheduleAllNotifications();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Notes App',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
      defaultTransition: Transition.cupertino,
      transitionDuration: const Duration(milliseconds: 300),
      localizationsDelegates: const [
        FlutterQuillLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US')],
      builder: (context, child) {
        return GestureDetector(
          // Translucent so a tap on any empty area still reaches this handler
          // and closes the keyboard, while inputs and buttons keep their taps.
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: child,
        );
      },
    );
  }
}
