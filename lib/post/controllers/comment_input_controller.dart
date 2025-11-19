// comment_input_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/post/models/comment_input_model.dart';

class CommentInputController with ChangeNotifier {
  late CommentInputModel _model;

  final TextEditingController textController = TextEditingController();
  final FocusNode focusNode = FocusNode();

  // Getters
  CommentInputModel get model => _model;
  User? get currentUser => FirebaseAuth.instance.currentUser;

  // 1. KHỞI TẠO
  void init(String postId, String postOwnerId, String? initialReplyToUsername) {
    _model = CommentInputModel(
      postId: postId,
      postOwnerId: postOwnerId,
      replyingToUsername: initialReplyToUsername,
    );

    // Nếu đang reply, điền sẵn text
    if (_model.replyingToUsername != null) {
      textController.text = "@${_model.replyingToUsername} ";
      // Check xem textController có text chưa để set selection an toàn
      if (textController.text.isNotEmpty) {
        textController.selection = TextSelection.fromPosition(
            TextPosition(offset: textController.text.length)
        );
      }
    }

    textController.addListener(_onTextChanged);
    _fetchCurrentUserInfo();
  }

  // Lấy thông tin user hiện tại để hiển thị avatar và tên khi comment
  Future<void> _fetchCurrentUserInfo() async {
    if (currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        _model.currentUserDisplayName = data['displayName'] ?? "Ai đó";
        _model.currentUserAvatarUrl = data['avatarUrl'] ?? "";
        notifyListeners();
      }
    } catch (e) {
      print("Lỗi lấy user info: $e");
    }
  }

  void _onTextChanged() {
    final bool canSendNow = textController.text.trim().isNotEmpty;
    if (canSendNow != _model.canSend) {
      _model.canSend = canSendNow;
      notifyListeners();
    }
  }

  // Yêu cầu focus vào ô nhập liệu (gọi từ View sau khi build xong)
  void requestFocus() {
    focusNode.requestFocus();
  }

  // Xóa chế độ Reply
  void clearReply() {
    _model.replyingToUsername = null;
    textController.clear();
    notifyListeners();
  }

  // 2. LOGIC GỬI COMMENT
  Future<void> submitComment(BuildContext context) async {
    final localizations = AppLocalizations.of(context);

    if (currentUser == null) {
      ToastUtil.showErrorToast(localizations.translate('loginRequiredToComment'));
      return;
    }

    if (!_model.canSend || _model.isSending) return;

    final content = textController.text.trim();

    _model.isSending = true;
    notifyListeners();

    try {
      // Logic xử lý text reply
      String finalContent = content;
      if (_model.replyingToUsername != null && !content.startsWith("@${_model.replyingToUsername}")) {
        finalContent = "@${_model.replyingToUsername} $content";
      }

      // Lưu vào Firestore
      await FirebaseFirestore.instance.collection('comments').add({
        'postId': _model.postId,
        'userId': currentUser!.uid,
        'username': _model.currentUserDisplayName,
        'avatarUrl': _model.currentUserAvatarUrl,
        'commentText': finalContent,
        'createdAt': FieldValue.serverTimestamp(),
        'likes': [],
      });

      // Cập nhật số lượng comment
      await FirebaseFirestore.instance.collection('posts').doc(_model.postId).update({
        'commentCount': FieldValue.increment(1)
      });

      // Gửi thông báo
      if (currentUser!.uid != _model.postOwnerId) {
        _sendNotification(_model.postOwnerId, 'comment', postId: _model.postId, preview: finalContent);
      }

      if (context.mounted) {
        ToastUtil.showToast(localizations.translate('commentPosted'));
        Navigator.pop(context);
      }

    } catch (e) {
      print("Lỗi comment: $e");
      if (context.mounted) {
        ToastUtil.showErrorToast("${localizations.translate('errorPostingComment')}: $e");
      }
      _model.isSending = false;
      notifyListeners();
    }
  }

  Future<void> _sendNotification(String targetUserId, String type, {String? postId, String? preview}) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(targetUserId)
          .collection('userNotifications')
          .add({
        'type': type,
        'fromUserId': currentUser!.uid,
        'fromUsername': _model.currentUserDisplayName,
        'postId': postId,
        'commentPreview': preview,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("Lỗi gửi thông báo: $e");
    }
  }

  @override
  void dispose() {
    textController.dispose();
    focusNode.dispose();
    super.dispose();
  }
}