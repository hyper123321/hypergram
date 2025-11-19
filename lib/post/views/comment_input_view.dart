// comment_input_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart';
import '/post/controllers/comment_input_controller.dart';
// import 'comment_input_model.dart';

class CommentInputSheet extends StatelessWidget {
  final String postId;
  final String postOwnerId;
  final String? initialReplyToUsername;

  const CommentInputSheet({
    Key? key,
    required this.postId,
    required this.postOwnerId,
    this.initialReplyToUsername,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CommentInputController(),
      child: _CommentInputView(
        postId: postId,
        postOwnerId: postOwnerId,
        initialReplyToUsername: initialReplyToUsername,
      ),
    );
  }
}

class _CommentInputView extends StatefulWidget {
  final String postId;
  final String postOwnerId;
  final String? initialReplyToUsername;

  const _CommentInputView({
    Key? key,
    required this.postId,
    required this.postOwnerId,
    this.initialReplyToUsername,
  }) : super(key: key);

  @override
  State<_CommentInputView> createState() => _CommentInputViewState();
}

class _CommentInputViewState extends State<_CommentInputView> {

  @override
  void initState() {
    super.initState();
    // Khởi tạo controller
    final controller = context.read<CommentInputController>();
    controller.init(widget.postId, widget.postOwnerId, widget.initialReplyToUsername);

    // Yêu cầu focus bàn phím sau khi render xong
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CommentInputController>();
    final controllerRead = context.read<CommentInputController>();
    final model = controller.model;

    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color inputFillColor = isLightMode ? Colors.grey[200]! : Colors.grey[800]!;
    final localizations = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Thanh kéo nhỏ (Handle)
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12.0, bottom: 8.0),
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2.0),
            ),
          ),

          // KHUNG NHẬP LIỆU
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                // Avatar User hiện tại
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: model.currentUserAvatarUrl.isNotEmpty
                      ? NetworkImage(model.currentUserAvatarUrl)
                      : null,
                  child: model.currentUserAvatarUrl.isEmpty
                      ? Icon(Icons.person, size: 20, color: Colors.grey[600])
                      : null,
                ),
                const SizedBox(width: 12),

                // TextField
                Expanded(
                  child: TextField(
                    controller: controller.textController,
                    focusNode: controller.focusNode,
                    minLines: 1,
                    maxLines: 5,
                    decoration: InputDecoration(
                        hintText: model.replyingToUsername != null
                            ? "Trả lời @${model.replyingToUsername}..."
                            : localizations.translate('writeCommentHint'),
                        filled: true,
                        fillColor: inputFillColor,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        // Nút Xóa Reply
                        suffixIcon: model.replyingToUsername != null
                            ? IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: controllerRead.clearReply,
                        )
                            : null
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (model.canSend && !model.isSending)
                        ? (_) => controllerRead.submitComment(context)
                        : null,
                  ),
                ),
                const SizedBox(width: 8),

                // Nút Gửi
                model.isSending
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(
                  icon: Icon(
                      Icons.send_rounded,
                      color: model.canSend
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey
                  ),
                  onPressed: model.canSend
                      ? () => controllerRead.submitComment(context)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}