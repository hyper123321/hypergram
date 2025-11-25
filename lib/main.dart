// main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:hypergram/services/theme/themeprovider.dart';
import 'firebase_options.dart';
import 'launcher/controllers/launcher_controller.dart';
import 'launcher/views/launcher_view.dart';
import 'services/notification_service.dart'; // Import NotificationService

// --- TẠO GLOBAL NAVIGATOR KEY ---
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
// --------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
    appleProvider: AppleProvider.appAttest,
  );

  // Khởi tạo Local Notification
  await NotificationService.initialize();

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final bool hasSeenOnboarding = await LauncherController.initializeAppServices();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LauncherController()),
      ],
      child: LauncherApp(hasSeenOnboarding: hasSeenOnboarding),
    ),
  );
}