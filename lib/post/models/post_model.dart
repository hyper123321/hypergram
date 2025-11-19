// post_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/utils/timeformat.dart';

class PostModel {
  final String id;
  final String userId;
  final String username;
  final String? userAvatarUrl;
  final String content;
  final List<String> imageUrls;
  final List<String> likes;
  final int commentCount;
  final String privacy;
  final List<dynamic> selectedFollowers;
  final List<dynamic> excludedFollowers;
  final DateTime? createdAt;

  PostModel({
    required this.id,
    required this.userId,
    required this.username,
    this.userAvatarUrl,
    required this.content,
    required this.imageUrls,
    required this.likes,
    required this.commentCount,
    required this.privacy,
    required this.selectedFollowers,
    required this.excludedFollowers,
    this.createdAt,
  });

  factory PostModel.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return PostModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      username: data['username'] ?? 'Người dùng',
      // userAvatarUrl sẽ được lấy riêng qua StreamBuilder trong View để đảm bảo realtime
      content: data['content'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      likes: List<String>.from(data['likes'] ?? []),
      commentCount: data['commentCount'] ?? 0,
      privacy: data['privacy'] ?? 'public',
      selectedFollowers: data['selectedFollowers'] ?? [],
      excludedFollowers: data['excludedFollowers'] ?? [],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  bool isLikedBy(String uid) {
    return likes.contains(uid);
  }

  String getTimeAgo() {
    if (createdAt == null) return '';
    return TimeFormatter.formatTimestamp(createdAt!);
  }
}