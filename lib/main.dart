// main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:hypergram/services/theme/themeprovider.dart';
import 'firebase_options.dart';
import 'launcher/controllers/launcher_controller.dart';
import 'launcher/views/launcher_view.dart';
// Import WelcomeView thay vì LanguageSelectorPage
import 'launcher/views/welcome_view.dart'; // <--- ĐÃ SỬA Ở ĐÂY

Future<void> main() async {
  // 1. Đảm bảo Flutter đã sẵn sàng
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Khởi tạo Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3. Cấu hình trình xử lý thông báo nền (background)
  // (Phải là một hàm top-level hoặc static)
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // 4. Lấy trạng thái onboarding và khởi tạo các dịch vụ
  final bool hasSeenOnboarding = await LauncherController.initializeAppServices();

  // 5. Chạy ứng dụng
  runApp(
    // Cung cấp ThemeProvider và LauncherController cho toàn bộ ứng dụng
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LauncherController()),
      ],
      // Gọi LauncherApp - nơi chứa logic điều hướng đến WelcomeView hoặc MainTabs
      child: LauncherApp(hasSeenOnboarding: hasSeenOnboarding),
    ),
  );
}