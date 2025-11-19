// detail_post_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/utils/timeformat.dart';

class DetailPostModel {
  final String id;
  final String userId;
  final String username;
  final String content;
  final List<String> imageUrls;
  final List<String> likes;
  final String privacy;
  final DateTime? createdAt;

  // State cục bộ cho UI
  int likeCount;
  bool isLiked;

  DetailPostModel({
    required this.id,
    required this.userId,
    required this.username,
    required this.content,
    required this.imageUrls,
    required this.likes,
    required this.privacy,
    this.createdAt,
    required this.likeCount,
    required this.isLiked,
  });

  factory DetailPostModel.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc, String? currentUserId) {
    final data = doc.data()!;
    final List<String> likesList = List<String>.from(data['likes'] ?? []);

    return DetailPostModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      username: data['username'] ?? 'Người dùng',
      content: data['content'] ?? '',
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      likes: likesList,
      privacy: data['privacy'] ?? 'public',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      likeCount: likesList.length,
      isLiked: currentUserId != null && likesList.contains(currentUserId),
    );
  }

  String getTimeAgo() {
    if (createdAt == null) return '';
    return TimeFormatter.formatTimestamp(createdAt!);
  }
}