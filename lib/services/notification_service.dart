// services/notification_service.dart
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  // --- CẤU HÌNH ---
  static const String _projectId = "hypergram-141104";
  static const String _channelId = 'high_importance_channel';
  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    await _localNotifications.initialize(initializationSettings);
  }

  static Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      _channelId,
      'Thông báo quan trọng',
      importance: Importance.max,
      priority: Priority.high,
    );
    const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title,
      body,
      platformDetails,
    );
  }

  static Future<void> sendNotificationToUser({
    required String targetUserId,
    required String type,
    String? postId,
    String? commentPreview,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid == targetUserId) return;

    try {
      String fromName = "Ai đó";
      final senderDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
      if (senderDoc.exists) {
        fromName = senderDoc.data()?['username'] ?? "Ai đó";
      }

      if (type != 'message') {
        await FirebaseFirestore.instance
            .collection('notifications')
            .doc(targetUserId)
            .collection('userNotifications')
            .add({
          'type': type,
          'fromUserId': currentUser.uid,
          'fromUsername': fromName,
          'postId': postId,
          'commentPreview': commentPreview,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      }

      String title = "Hypergram";
      String body = "Bạn có thông báo mới";

      switch (type) {
        case 'follow':
          title = "Người theo dõi mới";
          body = "$fromName đã bắt đầu theo dõi bạn.";
          break;
        case 'follow_request':
          title = "Yêu cầu theo dõi";
          body = "$fromName muốn theo dõi bạn.";
          break;
        case 'like':
          title = "Lượt thích mới";
          body = "$fromName đã thích bài viết của bạn.";
          break;
        case 'comment':
          title = "Bình luận mới";
          body = "$fromName đã bình luận: ${commentPreview ?? '...'}";
          break;
        case 'new_post':
          title = "Bài viết mới";
          body = "$fromName vừa đăng một bài viết mới.";
          break;
        case 'message':
        // TIN NHẮN: Tiêu đề là Tên người gửi, Nội dung là tin nhắn
          title = fromName;
          body = commentPreview ?? "Đã gửi một tin nhắn";
          break;
      }

      // D. Gửi Push kèm dữ liệu người gửi để App biết đường mở Chat
      await _sendHttpV1Push(
          targetUserId: targetUserId,
          title: title,
          body: body,
          data: {
            'type': type,
            'postId': postId ?? "",
            // QUAN TRỌNG: Gửi kèm ID và Tên của người gửi
            'senderId': currentUser.uid,
            'senderName': fromName,
            // 'click_action': 'FLUTTER_NOTIFICATION_CLICK' (đã thêm trong hàm dưới)
          }
      );

    } catch (e) {
      print("Lỗi NotificationService: $e");
    }
  }

  static Future<void> _sendHttpV1Push({
    required String targetUserId,
    required String title,
    required String body,
    required Map<String, String> data
  }) async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(targetUserId).get();
      if (!userDoc.exists) return;

      final String? token = userDoc.data()?['fcmToken'];
      if (token == null || token.isEmpty) return;

      final String? accessToken = await _getAccessToken();
      if (accessToken == null) return;

      // Thêm click_action mặc định để Android nhận diện intent
      data['click_action'] = 'FLUTTER_NOTIFICATION_CLICK';

      await http.post(
        Uri.parse('https://fcm.googleapis.com/v1/projects/$_projectId/messages:send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({
          'message': {
            'token': token,
            'notification': {'title': title, 'body': body},
            'data': data,
            'android': {
              'priority': 'high',
              'notification': {
                'channel_id': _channelId,
                'sound': 'default',
                'default_sound': true,
                'default_vibrate_timings': true,
                'default_light_settings': true,
              }
            }
          }
        }),
      );
    } catch (e) {
      print("Lỗi gửi Push HTTP: $e");
    }
  }

  static Future<String?> _getAccessToken() async {
    try {
      final jsonString = await rootBundle.loadString('lib/services/service_account.json');
      final accountCredentials = ServiceAccountCredentials.fromJson(jsonString);
      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final client = await clientViaServiceAccount(accountCredentials, scopes);
      return client.credentials.accessToken.data;
    } catch (e) {
      print("Lỗi lấy Access Token: $e");
      return null;
    }
  }
}