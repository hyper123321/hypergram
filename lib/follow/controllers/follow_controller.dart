// follow_controller.dart
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle; // Đọc file assets
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart'; // Tạo token bảo mật
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/user/views/login_view.dart';
import '/user/views/register_view.dart';

class FollowController {

  // --- QUAN TRỌNG: ĐIỀN PROJECT ID CỦA BẠN VÀO ĐÂY ---
  // Lấy Project ID tại: Firebase Console -> Project Settings -> General -> Project ID
  // Ví dụ: "hypergram-141104" (Dựa theo log bạn gửi lúc nãy)
  static const String _projectId = "hypergram-141104";
  // ----------------------------------------------------

  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  String? get currentUserEmail => FirebaseAuth.instance.currentUser?.email;

  String _currentUserDisplayName = "Ai đó";

  Future<void> fetchCurrentUsername() async {
    if (currentUserId == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId!).get();
      if (doc.exists && doc.data() != null) {
        _currentUserDisplayName = (doc.data()! as Map<String, dynamic>)['displayName'] ?? "Ai đó";
      }
    } catch (e) {
      print("Lỗi lấy tên user: $e");
    }
  }

  // --- CÁC STREAMS (KHÔNG ĐỔI) ---
  Stream<DocumentSnapshot>? getCurrentUserStream() {
    if (currentUserId == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>?> getOutgoingRequestsStream() {
    if (currentUserId == null) return Stream.value(null);
    return FirebaseFirestore.instance.collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getIncomingRequestsStream() {
    return FirebaseFirestore.instance.collection('followrequests')
        .where('receiverId', isEqualTo: currentUserId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUsersByIdsStream(List<String> ids) {
    if (ids.isEmpty) return Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .where(FieldPath.documentId, whereIn: ids)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllUsersStream() {
    return FirebaseFirestore.instance.collection('users').snapshots();
  }


  // --- LOGIC GỬI THÔNG BÁO (HTTP V1 - MỚI) ---

  // 1. Hàm lấy Access Token từ file service_account.json
  Future<String?> _getAccessToken() async {
    try {
      // --- THAY THẾ TRỰC TIẾP THÔNG TIN TỪ FILE JSON VÀO ĐÂY ---
      // Cách này giúp loại bỏ hoàn toàn lỗi do đọc file sai đường dẫn hay sai định dạng

      const String clientEmail = "firebase-adminsdk-xxxxx@your-project.iam.gserviceaccount.com"; // <--- DÁN EMAIL VÀO ĐÂY

      // LƯU Ý QUAN TRỌNG: Copy y nguyên dòng private_key trong file json (bao gồm cả \n)
      const String privateKey = "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCNWounQ5G7LQHj\n0YyIzsTOx3ePlt891b4Z6YA7bq5cAP+PWCaiVnUTz1kH5SmTVDmoE8xtrjDh0Z+B\ndVqsgXAYc6KrSFv/VgYcSMxT1TCzRH+M5Kqq6HTuXPt95qIOTWyqUsXKm+9j5ix8\nyTzZ3GLdLFnWM/3ZCjXPd/y9rvbzSVeXpGIZy5kDQeYv8opXgfJyg5t92Xu7H+k4\nwGuRlJvLwNJipsFnYqvwCkxh5/FDAKaoQt/F9cpMBzwl8PX4TmTjGsTPOM8vaA+k\n78UJWjDFm4/TkgLyvQzewlaxyp9WU+km5Sbz5xTXqnvvR1vauhDHHPoeanFUD/Te\njrH7Pg9fAgMBAAECggEADGacqNxrLQ4aQ9fO6fOl3XQvX4f/ZsfZKSHMj6o6nrSx\ntuwnW4eVNtsydthaaOPzOPUfsqGdBTqkMTHP9iFW6bY/V6J9+60a1SFn15T09E02\nmXA4Ls088Op0X8u7fOC6/0hKtOcwPcXkMkBfV8eXXsr0yK9//ioApYZjxGpUnOw5\nY8ExUNaoilfAV2pEYDN87ncCVD97GoEtusv3Ke0WoETkL1FW0JUooOLj1egxf2mE\n+L5cYSHcj+kxPFo+R3ZguSW/TkraVQ2kzjPdqrVkqI8rYqhI/WbBhVwBK4MngSh6\nGj+LGesYH+GDim0uZGP6us5JguCVxO4opVbtkLkQeQKBgQC9Op7sSx3H4HsVvWTK\nVIurfRKOqDBLhUMM8bcoeKdVf44rBMo8x1qevEus8AEKhLmhokySP8YpVV2jiOrR\nYJU6BkBZRZ9sGHwnZFvDogEZAOay/pGVwwXf6loM05p+2iOoPQ2siM7idc9hFDfK\nCr3JosZ4i9iL1K4nOsEe+h6WOQKBgQC/O0RqkDA840UlwEpkYRhgvb4iFYqVZT9o\nT8bamcAfkRQFr1HnaJ7ZtM0g2Gu/bCYv6Xkix6Z1fpDJ8h0F8ywDUqWjFNiQOG2Y\nKFOJyEcQ3njjm45YaCm+U2EeXZsZUyix4xyiF6US7Q8dQ0NcZplb4NBnNMAKbk9G\n+ONfrpESVwKBgQC6ETxX6Pzdn3QoSlUjRsMX2yI2OFdUyzLFNaD+ILWZspVe45Tg\n8r2+vDRFVrIPX7cQooBchm0aE6DBv032l9vkdGUt4vIB3ommSl6ZHWGq7mHqu7r3\n4g6SwOPPHPsbpO/O7EnXz6Zus505PiIlfy5jaLVzrz89L+IXHQTsqtEMsQKBgCJV\nC6VuGZr02pc6fKCk5fGIXzhTUbwcn1Ok7viUHfAM5eFXZob7O3mugh1hfYaybfCw\nI/VgjrwNawU2mItW6xH1ppMuzOqnltV4d/cGo+udZWrHpLiuisAGzCrdd1kGmwnE\n0oEvaY2KTepdBxzxtprOM9wzlj7JKyZ8zKWC+7ylAoGAYDTyZDWAeohP7RMvgREt\nG6dvirlfo61DvR+ygAqLDb9LD83qqtps8ijXL2TOQ4D35+nWCJPDGDg+bz2KcopY\nrDy4tO90vTmQ4WyvQlYlxLEP1+ACTHxG/wPjbVV9wOVSjFmUB+YWaAApemDpFIWN\n2AE5JXaS54VvNvK2WLVSd8g=\n-----END PRIVATE KEY-----\n";
    // Tạo credentials từ thông tin cứng
      final accountCredentials = ServiceAccountCredentials(
          clientEmail,
          ClientId(clientEmail), // Client ID thường dùng chính email
          privateKey
      );

      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final client = await clientViaServiceAccount(accountCredentials, scopes);

      return client.credentials.accessToken.data;
    } catch (e) {
      print("Lỗi lấy Access Token (Hardcode): $e");
      return null;
    }
  }

  // 2. Hàm gửi Push qua API V1 (CÓ LOG CHI TIẾT)
  Future<void> _sendPushNotification(String targetUserId, String title, String body) async {
    print("--- BẮT ĐẦU GỬI PUSH V1 ---");
    try {
      // 1. Lấy Token
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(targetUserId).get();
      if (!userDoc.exists) {
        print("LỖI: Không tìm thấy user trên Firestore");
        return;
      }

      final String? receiverToken = userDoc.data()?['fcmToken'];
      if (receiverToken == null || receiverToken.isEmpty) {
        print("LỖI: User này chưa có FCM Token (chưa đăng nhập bản mới)");
        return;
      }
      print("Target Token: $receiverToken");

      // 2. Lấy Access Token
      final String? accessToken = await _getAccessToken();
      if (accessToken == null) {
        print("LỖI: Không lấy được Access Token từ file JSON");
        return;
      }
      print("Đã lấy Access Token thành công");

      // 3. Gửi Request
      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/v1/projects/$_projectId/messages:send'),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(
          <String, dynamic>{
            'message': {
              'token': receiverToken,
              'notification': {
                'title': title,
                'body': body,
              },
              'data': {
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
                'type': 'follow',
              },
              // Cấu hình cho Android để đảm bảo hiện thông báo
              'android': {
                'priority': 'high',
                'notification': {
                  'channel_id': 'high_importance_channel', // Trùng với LauncherController
                  'sound': 'default',
                  'default_sound': true,
                  'default_vibrate_timings': true,
                  'default_light_settings': true,
                }
              }
            }
          },
        ),
      );

      print("Response Status: ${response.statusCode}");
      print("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        print("✅ GỬI THÔNG BÁO THÀNH CÔNG!");
      } else {
        print("❌ GỬI THẤT BẠI. Kiểm tra lại Project ID hoặc quyền Service Account.");
      }

    } catch (e) {
      print("❌ LỖI NGOẠI LỆ KHI GỬI PUSH: $e");
    }
    print("------------------------------");
  }

  // 3. Hàm tổng hợp: Lưu Firestore + Gửi Push
  Future<void> _sendNotification(String targetUserId, String type) async {
    if (currentUserId == null || currentUserId == targetUserId) return;

    // A. Lưu Firestore
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(targetUserId)
          .collection('userNotifications')
          .add({
        'type': type,
        'fromUserId': currentUserId,
        'fromUsername': _currentUserDisplayName,
        'postId': null,
        'commentPreview': null,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("Lỗi lưu Firestore: $e");
    }

    // B. Gửi Push
    String title = "Hypergram";
    String body = "Bạn có thông báo mới";

    if (type == 'follow') {
      title = "Người theo dõi mới";
      body = "$_currentUserDisplayName đã bắt đầu theo dõi bạn.";
    } else if (type == 'follow_request') {
      title = "Yêu cầu theo dõi";
      body = "$_currentUserDisplayName muốn theo dõi bạn.";
    }

    // Gọi hàm gửi V1
    await _sendPushNotification(targetUserId, title, body);
  }

  // --- LOGIC FOLLOW/UNFOLLOW (GIỮ NGUYÊN, ĐÃ SỬA TOAST) ---
  Future<void> toggleFollow(BuildContext context, String targetUserId, String targetAccountType, bool amIFollowingThisPerson) async {
    final localizations = AppLocalizations.of(context);

    if (currentUserId == null) return;
    if (currentUserId == targetUserId) return;

    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final targetUserRef = FirebaseFirestore.instance.collection('users').doc(targetUserId);
    final isPrivate = targetAccountType == 'private';

    final pendingRequestQuery = FirebaseFirestore.instance.collection('followrequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending');

    try {
      if (amIFollowingThisPerson) {
        // UNFOLLOW
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final targetUserDoc = await transaction.get(targetUserRef);
          int targetFollowerCount = (targetUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
          transaction.update(currentUserRef, {'friends': FieldValue.arrayRemove([targetUserId])});
          transaction.update(targetUserRef, {
            'followerCount': targetFollowerCount > 0 ? targetFollowerCount - 1 : 0,
            'followers': FieldValue.arrayRemove([currentUserId])
          });
        });
        ToastUtil.showToast(localizations.translate('unfollow'));

      } else if (isPrivate) {
        // PRIVATE: REQUEST
        final existingReq = await pendingRequestQuery.get();
        if (existingReq.docs.isNotEmpty) {
          await FirebaseFirestore.instance.runTransaction((transaction) async {
            transaction.delete(existingReq.docs.first.reference);
          });
          ToastUtil.showToast("Đã hủy yêu cầu theo dõi.");
        } else {
          final targetUserDoc = await targetUserRef.get();
          await FirebaseFirestore.instance.collection('followrequests').add({
            'senderId': currentUserId,
            'receiverId': targetUserId,
            'senderEmail': currentUserEmail ?? '',
            'receiverEmail': (targetUserDoc.data()?['email']) ?? '',
            'timestamp': FieldValue.serverTimestamp(),
            'status': 'pending',
          });

          ToastUtil.showToast("Đã gửi yêu cầu theo dõi.");
          _sendNotification(targetUserId, 'follow_request');
        }
      } else {
        // PUBLIC: FOLLOW NGAY
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final targetUserDoc = await transaction.get(targetUserRef);
          int targetFollowerCount = (targetUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;
          transaction.update(currentUserRef, {'friends': FieldValue.arrayUnion([targetUserId])});
          transaction.update(targetUserRef, {
            'followerCount': targetFollowerCount + 1,
            'followers': FieldValue.arrayUnion([currentUserId])
          });
        });

        ToastUtil.showToast("Đã theo dõi");
        _sendNotification(targetUserId, 'follow');
      }
    } catch (e) {
      print("Lỗi toggleFollow: $e");
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

  Future<void> handleRequest(BuildContext context, String requestId, String senderId, bool accept) async {
    if (currentUserId == null) return;
    // ... (Logic handle request giữ nguyên) ...
    // (Chỉ lưu ý là trong handleRequest cũ cũng cần gọi _sendNotification nếu accept)

    final requestRef = FirebaseFirestore.instance.collection('followrequests').doc(requestId);
    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(currentUserId);
    final senderUserRef = FirebaseFirestore.instance.collection('users').doc(senderId);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final requestDoc = await transaction.get(requestRef);
        if (!requestDoc.exists || requestDoc['status'] != 'pending') return;

        transaction.delete(requestRef);

        if (accept) {
          final currentUserDoc = await transaction.get(currentUserRef);
          int currentFollowerCount = (currentUserDoc.data() as Map<String, dynamic>?)?['followerCount'] ?? 0;

          transaction.update(senderUserRef, {'friends': FieldValue.arrayUnion([currentUserId])});
          transaction.update(currentUserRef, {
            'followerCount': currentFollowerCount + 1,
            'followers': FieldValue.arrayUnion([senderId])
          });

          // Gửi thông báo
          _sendNotification(senderId, 'follow');
        }
      });

      ToastUtil.showToast(accept ? "Đã xác nhận yêu cầu." : "Đã hủy yêu cầu.");

    } catch (e) {
      print("Lỗi handleRequest: $e");
      ToastUtil.showErrorToast('Lỗi: ${e.toString()}');
    }
  }

  void showLoginRequiredSheet(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).padding.bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(sheetContext).cardColor,
              borderRadius: BorderRadius.circular(16.0),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text("Bạn cần đăng nhập để theo dõi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
                        },
                        child: Text(localizations.translate('login')),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const Register()));
                        },
                        child: Text(localizations.translate('register')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}