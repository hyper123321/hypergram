// messages/models/messages_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class MessageFriendModel {
  final String uid;
  final String username;
  final String email;
  final String avatarUrl;

  MessageFriendModel({
    required this.uid,
    required this.username,
    required this.email,
    required this.avatarUrl,
  });

  // Factory để tạo từ Firestore Document
  factory MessageFriendModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return MessageFriendModel(
      uid: doc.id,
      // Ưu tiên username -> username -> name -> Unknown
      username: data['username'] ?? data['username'] ?? data['name'] ?? 'Người dùng',
      email: data['email'] ?? '',
      avatarUrl: data['avatarUrl'] ?? data['profile_image'] ?? '',
    );
  }
}