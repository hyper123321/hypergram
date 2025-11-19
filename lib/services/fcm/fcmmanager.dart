import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FcmManager {

  /// Lấy FCM Token và lưu vào Firestore
  static Future<void> saveTokenToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // Chỉ lưu khi đã đăng nhập

    try {
      // 1. Lấy Token của thiết bị
      String? token = await FirebaseMessaging.instance.getToken();
      if (token == null) {
        print("Không thể lấy FCM Token.");
        return;
      }

      print("FCM Token của thiết bị: $token");

      // 2. Lấy tham chiếu đến tài liệu người dùng
      final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

      // 3. Lấy dữ liệu token hiện có (nếu có)
      final doc = await userDocRef.get();
      List<String> tokens = [];
      if (doc.exists && (doc.data() as Map<String, dynamic>).containsKey('fcmTokens')) {
        // Lấy danh sách token cũ
        tokens = List<String>.from(doc.data()!['fcmTokens']);
      }

      // 4. Nếu token mới chưa có trong danh sách, thêm vào
      if (!tokens.contains(token)) {
        print("Token mới, đang lưu vào Firestore...");
        await userDocRef.update({
          // FieldValue.arrayUnion đảm bảo không bị trùng lặp
          'fcmTokens': FieldValue.arrayUnion([token])
        });
      } else {
        print("Token đã tồn tại.");
      }

    } catch (e) {
      print("Lỗi khi lưu FCM Token: $e");
    }
  }

  /// (Tùy chọn) Xóa Token khi đăng xuất
  static Future<void> removeTokenFromFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      String? token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;

      final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await userDocRef.update({
        'fcmTokens': FieldValue.arrayRemove([token])
      });
      print("Đã xóa FCM Token khi đăng xuất.");
    } catch (e) {
      print("Lỗi khi xóa FCM Token: $e");
    }
  }
}