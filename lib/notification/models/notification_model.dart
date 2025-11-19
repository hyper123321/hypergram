// notification_model.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/timeformat.dart';

class NotificationModel {
  final String id;
  final String type;
  final String fromUsername;
  final String? postId;
  final String? commentPreview;
  final DateTime? timestamp;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.type,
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
      default: return Icons.notifications;
    }
  }

  Color getIconColor(ColorScheme colorScheme) {
    switch (type) {
      case 'like': return Colors.pinkAccent;
      case 'comment': return colorScheme.primary;
      case 'follow': return Colors.green;
      case 'follow_request': return Colors.orangeAccent;
      default: return colorScheme.onSurfaceVariant;
    }
  }

  String getText(AppLocalizations localizations) {
    switch (type) {
      case 'like':
        return "$fromUsername đã thích bài viết của bạn.";
      case 'comment':
        String preview = commentPreview ?? '...';
        if (preview.length > 50) preview = preview.substring(0, 50) + "...";
        return "$fromUsername đã bình luận: \"$preview\"";
      case 'follow':
        return "$fromUsername đã bắt đầu theo dõi bạn.";
      case 'follow_request':
        return "$fromUsername đã gửi yêu cầu theo dõi bạn.";
      default:
        return "Bạn có thông báo mới.";
    }
  }
}