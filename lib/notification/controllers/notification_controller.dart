// notification_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationController {

  // 1. AUTH STREAM
  Stream<User?> get authStateChanges => FirebaseAuth.instance.authStateChanges();

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // 2. NOTIFICATION STREAM
  Stream<QuerySnapshot> getNotificationsStream(String userId) {
    return FirebaseFirestore.instance
        .collection('notifications')
        .doc(userId)
        .collection('userNotifications')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots();
  }

  // 3. HÀM XỬ LÝ KHI CLICK VÀO THÔNG BÁO
  void onNotificationTap(BuildContext context, String? postId, String type) {
    // TODO: Thêm logic điều hướng ở đây
    // Ví dụ:
    // if (postId != null) {
    //   Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetail(postId)));
    // } else if (type == 'follow') {
    //   Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfile()));
    // }
    print("Tapped notification: type=$type, postId=$postId");
  }
}