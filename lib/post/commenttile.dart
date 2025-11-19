import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/timeformat.dart';
import '/services/utils/toastutil.dart';

class CommentTile extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> commentDoc;
  final Function(String username) onReply;

  const CommentTile({
    Key? key,
    required this.commentDoc,
    required this.onReply,
  }) : super(key: key);

  @override
  State<CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<CommentTile> {
  bool _isLiked = false;
  int _likeCount = 0;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _updateLikeState();
  }

  @override
  void didUpdateWidget(covariant CommentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.commentDoc.id != oldWidget.commentDoc.id) {
      _updateLikeState();
    }
  }

  void _updateLikeState() {
    if (!widget.commentDoc.exists || widget.commentDoc.data() == null) return;
    final commentData = widget.commentDoc.data()!;
    final List<dynamic> likes = commentData['likes'] ?? [];
    if (mounted) {
      setState(() {
        _likeCount = likes.length;
        _isLiked = _currentUser != null && likes.contains(_currentUser!.uid);
      });
    }
  }

  Future<void> _toggleLike() async {
    if (_currentUser == null) {
      ToastUtil.showErrorToast('loginRequiredToLikeComment'.tr(context));
      return;
    }
    final ref = widget.commentDoc.reference;
    bool newLiked = !_isLiked;
    int newCount = newLiked ? _likeCount + 1 : _likeCount - 1;

    setState(() {
      _isLiked = newLiked;
      _likeCount = newCount;
    });

    try {
      await ref.update({
        'likes': newLiked
            ? FieldValue.arrayUnion([_currentUser!.uid])
            : FieldValue.arrayRemove([_currentUser!.uid])
      });
    } catch (e) {
      print("Lỗi like comment: $e");
      if (mounted) _updateLikeState();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color defaultActionColor = Colors.grey.shade600;

    if (!widget.commentDoc.exists || widget.commentDoc.data() == null) return const SizedBox.shrink();

    final commentData = widget.commentDoc.data()!;
    final String username = commentData['username'] ?? 'anonymous'.tr(context);
    final String commentText = commentData['commentText'] ?? '';
    final Timestamp? timestamp = commentData['createdAt'];
    final String date = timestamp != null
        ? TimeFormatter.formatTimestamp(timestamp.toDate())
        : 'unknownDate'.tr(context);
    final String avatarUrl = commentData['avatarUrl'] ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: colorScheme.secondaryContainer,
            backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
            child: avatarUrl.isEmpty
                ? Text(username.isNotEmpty ? username.substring(0, 1).toUpperCase() : '?',
                style: TextStyle(color: colorScheme.onSecondaryContainer, fontSize: 14))
                : null,
          ),
          const SizedBox(width: 12),

          // Nội dung
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color, fontSize: 14),
                    children: [
                      TextSpan(
                        text: "$username ",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(
                        text: commentText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(date, style: TextStyle(fontSize: 12, color: defaultActionColor)),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => widget.onReply(username),
                      child: Text(
                        'reply'.tr(context),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: defaultActionColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // SỬA: NÚT LIKE (THUMB_UP)
          const SizedBox(width: 8),
          Column(
            children: [
              GestureDetector(
                onTap: _toggleLike,
                child: Icon(
                  _isLiked ? Icons.thumb_up : Icons.thumb_up_outlined, // Đổi icon
                  size: 16,
                  color: _isLiked ? colorScheme.primary : defaultActionColor, // Đổi màu
                ),
              ),
              if (_likeCount > 0)
                Text(
                  "$_likeCount",
                  style: TextStyle(fontSize: 10, color: defaultActionColor),
                ),
            ],
          )
        ],
      ),
    );
  }
}