// messages/models/messages_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class MessageUserModel {
  final String uid;
  final String username;
  final String email;
  final String avatarUrl;
  final bool isFollower; // Trạng thái: Người này có đang follow mình không

  MessageUserModel({
    required this.uid,
    required this.username,
    required this.email,
    required this.avatarUrl,
    this.isFollower = false,
  });

  factory MessageUserModel.fromDocument(DocumentSnapshot doc, {List<String>? myFollowerIds}) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final uid = doc.id;

    // Kiểm tra xem user này có nằm trong danh sách follower của mình không
    bool isFollower = false;
    if (myFollowerIds != null) {
      isFollower = myFollowerIds.contains(uid);
    }

    return MessageUserModel(
      uid: uid,
      username: data['username'] ?? data['username'] ?? 'Người dùng',
      email: data['email'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
      isFollower: isFollower,
    );
  }
}