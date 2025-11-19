// comment_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/utils/timeformat.dart';

class CommentModel {
  final String id;
  final DocumentReference reference; // Để update like
  final String username;
  final String commentText;
  final String avatarUrl;
  final DateTime? createdAt;
  final List<String> likes;

  // State cục bộ cho UI (Mutable)
  int likeCount;
  bool isLiked;

  CommentModel({
    required this.id,
    required this.reference,
    required this.username,
    required this.commentText,
    required this.avatarUrl,
    this.createdAt,
    required this.likes,
    required this.likeCount,
    required this.isLiked,
  });

  factory CommentModel.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc, String? currentUserId) {
    final data = doc.data()!;
    final List<String> likesList = List<String>.from(data['likes'] ?? []);

    return CommentModel(
      id: doc.id,
      reference: doc.reference,
      username: data['username'] ?? '', // Sẽ xử lý text 'anonymous' ở View hoặc Controller
      commentText: data['commentText'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      likes: likesList,
      likeCount: likesList.length,
      isLiked: currentUserId != null && likesList.contains(currentUserId),
    );
  }

  String getTimeAgo() {
    if (createdAt == null) return '';
    return TimeFormatter.formatTimestamp(createdAt!);
  }
}