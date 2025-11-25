// messages/controllers/messages_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/messages_model.dart';
import '../views/chat_view.dart';
import '../views/message_search_view.dart'; // Import View mới

class MessagesController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  Stream<QuerySnapshot> getFriendsListStream() {
    if (currentUserId == null) return const Stream.empty();
    return _firestore.collection('users').doc(currentUserId).collection('friends').snapshots();
  }

  Future<MessageFriendModel?> getUserDetail(String friendId) async {
    try {
      final doc = await _firestore.collection('users').doc(friendId).get();
      if (doc.exists) {
        return MessageFriendModel.fromDocument(doc);
      }
    } catch (e) {
      print("Lỗi lấy thông tin: $e");
    }
    return null;
  }

  void navigateToChat(BuildContext context, MessageFriendModel friend) {
    if (currentUserId == null) return;
    List<String> ids = [currentUserId!, friend.uid];
    ids.sort();
    String chatRoomId = ids.join("_");

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          chatRoomId: chatRoomId,
          receiverName: friend.username,
          receiverId: friend.uid,
        ),
      ),
    );
  }

  // Hàm điều hướng sang trang tìm kiếm tin nhắn
  void navigateToMessageSearch(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MessageSearchPage()),
    );
  }
}