// launcher/launcher_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '/launcher/models/launcher_model.dart';

// Khởi tạo plugin Local Notification
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

// Định nghĩa kênh thông báo (Quan trọng cho Android)
const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', // ID này phải trùng với code gửi bên FollowController
  'Thông báo quan trọng', // Tên hiển thị trong cài đặt
  description: 'Kênh này dùng cho các thông báo tương tác',
  importance: Importance.max, // Mức độ quan trọng cao nhất để "nổi" lên
  playSound: true,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Nhận thông báo chạy nền: ${message.messageId}');
}

class LauncherController with ChangeNotifier {
  Locale? _locale;
  Locale? get locale => _locale;

  static Future<bool> initializeAppServices() async {
    final prefs = await SharedPreferences.getInstance();
    await _initializeNotifications();
    final bool hasSeenOnboarding = prefs.getBool(ONBOARDING_KEY) ?? false;
    return hasSeenOnboarding;
  }

  static Future<void> _initializeNotifications() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // 1. Xin quyền (Bắt buộc cho iOS và Android 13+)
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    print('Quyền thông báo: ${settings.authorizationStatus}');

    // 2. Lấy Token và lưu Firestore
    try {
      String? token = await messaging.getToken();
      print("FCM Token của máy này: $token");

      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && token != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .update({'fcmToken': token});
        print("--> Đã cập nhật FCM Token lên Firestore");
      }
    } catch (e) {
      print("Lỗi lưu FCM token: $e");
    }

    // 3. Cấu hình hiển thị khi App đang mở (Foreground) - QUAN TRỌNG
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true, // Hiện thông báo
      badge: true,
      sound: true, // Phát âm thanh
    );

    // 4. Cấu hình Local Notification (Để hiển thị UI custom nếu cần)
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Tạo kênh
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // 5. Lắng nghe tin nhắn khi App đang mở
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('--> Nhận tin nhắn Foreground: ${message.notification?.title}');

      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      // Nếu có thông báo, hiện nó lên bằng Local Notification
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
                importance: Importance.max,
                priority: Priority.high,
                playSound: true,
              ),
            ));
      }
    });
  }

  Future<void> setupInteractedMessage() async {
    // Xử lý khi click vào thông báo lúc app tắt
    RemoteMessage? initialMessage =
    await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }
    // Xử lý khi click vào thông báo lúc app chạy nền
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }

  void _handleMessage(RemoteMessage message) {
    print("User ấn vào thông báo: ${message.data}");
  }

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
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (newLocale == null) {
      await prefs.remove(LOCALE_KEY);
    } else {
      await prefs.setString(LOCALE_KEY, newLocale.languageCode);
    }
  }

  static void setLocaleForContext(BuildContext context, Locale? newLocale) {
    context.read<LauncherController>().setLocale(newLocale);
  }
}