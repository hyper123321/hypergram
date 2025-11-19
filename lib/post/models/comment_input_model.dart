// comment_input_model.dart

class CommentInputModel {
  final String postId;
  final String postOwnerId;

  // State
  String? replyingToUsername;
  bool isSending = false;
  bool canSend = false;
  String currentUserDisplayName = "Ai đó";
  String currentUserAvatarUrl = "";

  CommentInputModel({
    required this.postId,
    required this.postOwnerId,
    this.replyingToUsername,
  });
}