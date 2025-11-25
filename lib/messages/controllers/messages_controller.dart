// messages/controllers/messages_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/messages_model.dart';
import '../views/chat_view.dart';
import '../views/message_search_view.dart';

class MessagesController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // 1. STREAMS
  Stream<QuerySnapshot> getFriendsListStream() {
    if (currentUserId == null) return const Stream.empty();
    return _firestore.collection('users').doc(currentUserId).collection('friends').snapshots();
  }

  Stream<DocumentSnapshot> getCurrentUserStream() {
    if (currentUserId == null) return const Stream.empty();
    return _firestore.collection('users').doc(currentUserId).snapshots();
  }

  Stream<QuerySnapshot> getAllUsersStream() {
    return _firestore.collection('users').limit(50).snapshots();
  }

  // 2. FUTURE
  Future<MessageUserModel?> getUserDetail(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return MessageUserModel.fromDocument(doc);
      }
    } catch (e) {
      print("Lỗi lấy thông tin user: $e");
    }
    return null;
  }

  // 3. NAVIGATION

  // --- HÀM ĐÃ SỬA: Nhận vào MessageUserModel ---
  void navigateToChat(BuildContext context, MessageUserModel user) {
    if (currentUserId == null) return;

    // Tạo ID phòng chat
    List<String> ids = [currentUserId!, user.uid];
    ids.sort();
    String chatRoomId = ids.join("_");

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          chatRoomId: chatRoomId,
          receiverName: user.username,
          receiverId: user.uid,
        ),
      ),
    );
  }
  // ---------------------------------------------

  // Hàm hỗ trợ gọi nhanh bằng ID và Tên (nếu cần dùng ở nơi khác chưa có Model)
  void navigateToChatById(BuildContext context, String uid, String name) {
    if (currentUserId == null) return;
    List<String> ids = [currentUserId!, uid];
    ids.sort();
    String chatRoomId = ids.join("_");

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          chatRoomId: chatRoomId,
          receiverName: name,
          receiverId: uid,
        ),
      ),
    );
  }

  void navigateToMessageSearch(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MessageSearchPage()),
    );
  }
}