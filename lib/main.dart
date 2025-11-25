// main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
// --- THÊM IMPORT NÀY ---
import 'package:firebase_app_check/firebase_app_check.dart';
// -----------------------
import 'package:hypergram/services/theme/themeprovider.dart';
import 'firebase_options.dart';
import 'launcher/controllers/launcher_controller.dart';
import 'launcher/views/launcher_view.dart';

Future<void> main() async {
  // 1. Đảm bảo Flutter đã sẵn sàng
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Khởi tạo Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // --- THÊM ĐOẠN NÀY ĐỂ SỬA LỖI APP CHECK ---
  // Sử dụng AndroidProvider.debug để chạy trên Emulator/Máy ảo mà không bị chặn
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
    appleProvider: AppleProvider.appAttest,
  );
  // ------------------------------------------

  // 3. Cấu hình trình xử lý thông báo nền (background)
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // 4. Lấy trạng thái onboarding và khởi tạo các dịch vụ
  final bool hasSeenOnboarding = await LauncherController.initializeAppServices();

  // 5. Chạy ứng dụng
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