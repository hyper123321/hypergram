// launcher/controllers/launcher_controller.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../models/launcher_model.dart';
import '../../main.dart'; // Import main để lấy navigatorKey

// Import các trang đích
import '../../messages/views/chat_view.dart';
import '../../follow/views/follow_profile_view.dart';
import '../../post/views/detail_post_view.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'Thông báo quan trọng',
  importance: Importance.max,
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
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    try {
      String? token = await messaging.getToken();
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && token != null) {
        await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).update({'fcmToken': token});
      }
    } catch (e) { print("Lỗi token: $e"); }

    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);

    // Lưu ý: InitializationSettings đã được chuyển sang NotificationService hoặc để ở main
    // Nhưng để đảm bảo callback hoạt động, ta có thể init lại ở đây với callback click
    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    final InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      // XỬ LÝ KHI BẤM VÀO THÔNG BÁO NỔI (FOREGROUND)
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          final data = jsonDecode(response.payload!);
          _handleNotificationData(data);
        }
      },
    );

    await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(channel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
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
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
          payload: jsonEncode(message.data),
        );
      }
    });
  }

  // --- HÀM XỬ LÝ LOGIC CHUYỂN TRANG ---

  // Hàm này sẽ được gọi từ LauncherApp (initState)
  Future<void> setupInteractedMessage() async {
    // 1. App đang tắt -> Mở lên từ thông báo (Initial Message)
    RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      // Đợi một chút để App build xong Navigator
      Future.delayed(const Duration(seconds: 1), () {
        _handleMessage(initialMessage);
      });
    }

    // 2. App chạy nền -> Bấm thông báo (Stream)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleMessage(message);
    });
  }

  void _handleMessage(RemoteMessage message) {
    print("User tapped on notification (FCM). Data: ${message.data}");
    _handleNotificationData(message.data);
  }

  // Hàm xử lý chung (static để gọi được từ callback local notification nếu cần,
  // nhưng ở đây ta dùng instance method và gọi qua _handleMessage)
  static void _handleNotificationData(Map<String, dynamic> data) {
    final type = data['type'];
    final context = navigatorKey.currentContext; // Lấy context từ GlobalKey

    if (context == null) {
      print("Lỗi: Navigator context là null, không thể chuyển trang.");
      return;
    }

    if (type == 'message') {
      final String? senderId = data['senderId'];
      final String? senderName = data['senderName'];
      final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

      if (senderId != null && currentUserId != null) {
        List<String> ids = [currentUserId, senderId];
        ids.sort();
        String chatRoomId = ids.join("_");

        // Dùng navigatorKey để push
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (context) => ChatPage(
              chatRoomId: chatRoomId,
              receiverName: senderName ?? "Người dùng",
              receiverId: senderId,
            ),
          ),
        );
      }
    }
    else if (type == 'follow' || type == 'follow_request') {
      final String? senderId = data['senderId'];
      if (senderId != null) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (context) => FollowProfilePage(targetUserId: senderId)),
        );
      }
    }
    else if (type == 'like' || type == 'comment' || type == 'new_post') {
      final String? postId = data['postId'];
      if (postId != null && postId.isNotEmpty) {
        FirebaseFirestore.instance.collection('posts').doc(postId).get().then((doc) {
          if (doc.exists) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(builder: (context) => DetailPostPage(postSnapshot: doc)),
            );
          }
        });
      }
    }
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