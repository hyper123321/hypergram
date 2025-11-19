// comment_tile_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '/services/localization/stringextensions.dart';

import '/post/controllers/comment_controller.dart';
// import 'comment_model.dart';

class CommentTile extends StatelessWidget {
  final DocumentSnapshot<Map<String, dynamic>> commentDoc;
  final Function(String username) onReply;

  const CommentTile({
    Key? key,
    required this.commentDoc,
    required this.onReply,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Mỗi CommentTile có một Controller riêng biệt
    return ChangeNotifierProvider(
      create: (_) => CommentController(),
      child: _CommentTileInner(commentDoc: commentDoc, onReply: onReply),
    );
  }
}

class _CommentTileInner extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> commentDoc;
  final Function(String username) onReply;

  const _CommentTileInner({
    Key? key,
    required this.commentDoc,
    required this.onReply,
  }) : super(key: key);

  @override
  State<_CommentTileInner> createState() => _CommentTileInnerState();
}

class _CommentTileInnerState extends State<_CommentTileInner> {

  @override
  void initState() {
    super.initState();
    // Khởi tạo dữ liệu cho controller
    context.read<CommentController>().init(widget.commentDoc);
  }

  @override
  void didUpdateWidget(covariant _CommentTileInner oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Cập nhật lại nếu doc thay đổi (ví dụ khi scroll hoặc realtime update)
    if (widget.commentDoc.id != oldWidget.commentDoc.id ||
        widget.commentDoc.data() != oldWidget.commentDoc.data()) {
      context.read<CommentController>().init(widget.commentDoc);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CommentController>();
    final controllerRead = context.read<CommentController>();
    final model = controller.model;

    if (!widget.commentDoc.exists || widget.commentDoc.data() == null) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final Color defaultActionColor = Colors.grey.shade600;

    // Xử lý tên hiển thị (nếu rỗng thì hiện 'Ẩn danh')
    final String displayUsername = model.username.isNotEmpty
        ? model.username
        : 'anonymous'.tr(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: colorScheme.secondaryContainer,
            backgroundImage: model.avatarUrl.isNotEmpty ? NetworkImage(model.avatarUrl) : null,
            child: model.avatarUrl.isEmpty
                ? Text(
              displayUsername.substring(0, 1).toUpperCase(),
              style: TextStyle(color: colorScheme.onSecondaryContainer, fontSize: 14),
            )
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
                        text: "$displayUsername ",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(
                        text: model.commentText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(model.getTimeAgo(), style: TextStyle(fontSize: 12, color: defaultActionColor)),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => controllerRead.reply(widget.onReply),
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

          // Nút Like
          const SizedBox(width: 8),
          Column(
            children: [
              GestureDetector(
                onTap: () => controllerRead.toggleLike(context),
                child: Icon(
                  model.isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                  size: 16,
                  color: model.isLiked ? colorScheme.primary : defaultActionColor,
                ),
              ),
              if (model.likeCount > 0)
                Text(
                  "${model.likeCount}",
                  style: TextStyle(fontSize: 10, color: defaultActionColor),
                ),
            ],
          )
        ],
      ),
    );
  }
}