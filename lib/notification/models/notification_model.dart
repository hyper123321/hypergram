import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/timeformat.dart';

class NotificationModel {
  final String id;
  final String type; // 'like', 'comment', 'follow', 'follow_request', 'new_post'
  final String fromUserId; // ID người gửi để navigate
  final String fromUsername;
  final String? postId; // ID bài viết để navigate
  final String? commentPreview;
  final DateTime? timestamp;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.type,
    required this.fromUserId,
    required this.fromUsername,
    this.postId,
    this.commentPreview,
    this.timestamp,
    required this.isRead,
  });

  factory NotificationModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      type: data['type'] ?? 'unknown',
      fromUserId: data['fromUserId'] ?? '',
      fromUsername: data['fromUsername'] ?? 'Ai đó',
      postId: data['postId'],
      commentPreview: data['commentPreview'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
      isRead: data['isRead'] ?? false,
    );
  }

  String getTimeAgo() {
    if (timestamp == null) return '';
    return TimeFormatter.formatTimestamp(timestamp!);
  }

  IconData getIcon() {
    switch (type) {
      case 'like': return Icons.favorite;
      case 'comment': return Icons.comment_outlined;
      case 'follow': return Icons.person_add_alt_1;
      case 'follow_request': return Icons.person_search;
      case 'new_post': return Icons.article_outlined;
      default: return Icons.notifications;
    }
  }

  Color getIconColor(ColorScheme colorScheme) {
    switch (type) {
      case 'like': return Colors.pinkAccent;
      case 'comment': return colorScheme.primary;
      case 'follow': return Colors.green;
      case 'follow_request': return Colors.orangeAccent;
      case 'new_post': return Colors.purpleAccent;
      default: return colorScheme.onSurfaceVariant;
    }
  }

  String getText(AppLocalizations localizations) {
    // Bạn có thể dùng localizations.translate() ở đây nếu muốn đa ngôn ngữ chuẩn
    switch (type) {
      case 'like':
        return "$fromUsername đã thích bài viết của bạn.";
      case 'comment':
        String preview = commentPreview ?? '...';
        if (preview.length > 50) preview = "${preview.substring(0, 50)}...";
        return "$fromUsername đã bình luận: \"$preview\"";
      case 'follow':
        return "$fromUsername đã bắt đầu theo dõi bạn.";
      case 'follow_request':
        return "$fromUsername đã gửi yêu cầu theo dõi bạn.";
      case 'new_post':
        return "$fromUsername vừa đăng một bài viết mới.";
      default:
        return "Bạn có thông báo mới.";
    }
  }
}