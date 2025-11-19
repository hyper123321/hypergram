// launcher/launcher_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '/launcher/models/launcher_model.dart'; // Import model

// --- KHỞI TẠO FCM & LOCAL NOTIFICATIONS ---
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.max,
  playSound: true,
);

// HÀM XỬ LÝ BACKGROUND (BẮT BUỘC LÀ TOP-LEVEL)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Không cần gọi Firebase.initializeApp ở đây nữa vì nó đã được gọi trong main()
  print('Handling a background message ${message.messageId}');
}
// --- KẾT THÚC KHỞI TẠO FCM ---

class LauncherController with ChangeNotifier {
  Locale? _locale;
  Locale? get locale => _locale;

  // 1. HÀM KHỞI TẠO TỔNG (Được gọi từ main.dart)
  static Future<bool> initializeAppServices() async {
    // Lấy SharedPreferences
    final prefs = await SharedPreferences.getInstance();

    // Khởi tạo tất cả dịch vụ thông báo
    await _initializeNotifications();

    // Kiểm tra onboarding
    final bool hasSeenOnboarding = prefs.getBool(ONBOARDING_KEY) ?? false;
    return hasSeenOnboarding;
  }

  // 2. LOGIC KHỞI TẠO NOTIFICATION
  static Future<void> _initializeNotifications() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Yêu cầu quyền
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Lấy FCM token
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      print("FCM Token: $token");
    } catch (e) {
      print("Lỗi lấy FCM token: $e");
    }

    // Tạo kênh thông báo cho Android
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Cấu hình hiển thị thông báo khi ứng dụng đang mở (foreground)
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Lắng nghe thông báo khi đang ở foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
            notification.hashCode,
            notification.title,
            notification.body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                channel.id,
                channel.name,
                channelDescription: channel.description,
                icon: '@mipmap/ic_launcher',
              ),
            ));
      }
    });
  }

  // 3. LOGIC XỬ LÝ KHI USER NHẤN VÀO THÔNG BÁO
  Future<void> setupInteractedMessage() async {
    // Xử lý khi app mở từ thông báo (lúc app đang tắt)
    RemoteMessage? initialMessage =
    await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }

    // Xử lý khi app mở từ thông báo (lúc app đang ở background)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }

  void _handleMessage(RemoteMessage message) {
    // TODO: Thêm logic điều hướng tại đây
    print("User tapped on notification: ${message.data}");
  }

  // 4. LOGIC QUẢN LÝ NGÔN NGỮ (LOCALE)
  Future<void> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final localeCode = prefs.getString(LOCALE_KEY);
    if (localeCode != null) {
      _locale = Locale(localeCode);
      notifyListeners();
    }
  }

  Future<void> setLocale(Locale? newLocale) async {
    _locale = newLocale;
    notifyListeners(); // Cập nhật UI

    // Lưu vào bộ nhớ
    final prefs = await SharedPreferences.getInstance();
    if (newLocale == null) {
      await prefs.remove(LOCALE_KEY);
    } else {
      await prefs.setString(LOCALE_KEY, newLocale.languageCode);
    }
  }

  // Hàm static để các widget con có thể gọi
  static void setLocaleForContext(BuildContext context, Locale? newLocale) {
    // Lấy controller từ Provider và gọi hàm setLocale
    context.read<LauncherController>().setLocale(newLocale);
  }
}