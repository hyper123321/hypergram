// detail_post_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/post/views/comment_input_view.dart';

// --- SỬA IMPORT ---
import 'post_functions_controller.dart'; // Đổi từ postfunction.dart
// -----------------

import '/post/models/detail_post_model.dart';

class DetailPostController with ChangeNotifier {
  late DetailPostModel _post;
  String _currentUserDisplayName = "Ai đó";

  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;

  // Getters
  DetailPostModel get post => _post;

  // 1. KHỞI TẠO
  Future<void> init(DocumentSnapshot<Map<String, dynamic>> snapshot) async {
    _post = DetailPostModel.fromSnapshot(snapshot, currentUserId);
    notifyListeners();
    await _fetchCurrentUsername();
  }

  Future<void> _fetchCurrentUsername() async {
    if (currentUserId == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId!).get();
      if (doc.exists && doc.data() != null) {
        _currentUserDisplayName = (doc.data()! as Map<String, dynamic>)['displayName'] ?? "Ai đó";
      }
    } catch (e) {
      print("Lỗi lấy tên user: $e");
    }
  }

  // 2. STREAM COMMENTS
  Stream<QuerySnapshot<Map<String, dynamic>>> getCommentsStream() {
    return FirebaseFirestore.instance
        .collection('comments')
        .where('postId', isEqualTo: _post.id)
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // 3. LOGIC LIKE (Optimistic UI)
  Future<void> toggleLike(BuildContext context) async {
    final localizations = AppLocalizations.of(context);

    if (currentUserId == null) {
      ToastUtil.showErrorToast(localizations.translate('loginRequiredToLikePost'));
      return;
    }

    // Cập nhật UI ngay lập tức
    final bool previousLiked = _post.isLiked;
    if (_post.isLiked) {
      _post.likeCount--;
      _post.isLiked = false;
    } else {
      _post.likeCount++;
      _post.isLiked = true;
    }
    notifyListeners();

    // Cập nhật Firestore
    final postRef = FirebaseFirestore.instance.collection('posts').doc(_post.id);
    try {
      await postRef.update({
        'likes': previousLiked
            ? FieldValue.arrayRemove([currentUserId])
            : FieldValue.arrayUnion([currentUserId])
      });

      if (!previousLiked && currentUserId != _post.userId) {
        _sendNotification(_post.userId, 'like', postId: _post.id);
      }
    } catch (e) {
      print('Lỗi cập nhật like: $e');
      // Revert nếu lỗi
      if (_post.isLiked) {
        _post.likeCount--;
        _post.isLiked = false;
      } else {
        _post.likeCount++;
        _post.isLiked = true;
      }
      notifyListeners();
      if (context.mounted) ToastUtil.showErrorToast(localizations.translate('errorLikingPost'));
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
        'fromUserId': currentUserId,
        'fromUsername': _currentUserDisplayName,
        'postId': postId,
        'commentPreview': preview,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("Lỗi gửi noti: $e");
    }
  }

  // 4. CÁC HÀNH ĐỘNG KHÁC
  void openCommentPopup(BuildContext context, {String? replyToUsername}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentInputSheet(
        postId: _post.id,
        postOwnerId: _post.userId,
        initialReplyToUsername: replyToUsername,
      ),
    );
  }

  // Gọi hàm từ PostFunctionsController
  void showPostOptions(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final isOwner = (currentUser?.uid == _post.userId);
    final hasText = _post.content.isNotEmpty;
    final hasImage = _post.imageUrls.isNotEmpty;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(sheetContext).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16.0)),
          ),
          padding: EdgeInsets.only(
              top: 16.0, left: 16.0, right: 16.0,
              bottom: 16.0 + MediaQuery.of(sheetContext).padding.bottom
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, color: Colors.grey.shade400),
              const SizedBox(height: 16),

              if (isOwner) ...[
                // SỬA: PostFunctionsController.editPost
                _buildOptionItem(context, Icons.edit_outlined, "Chỉnh sửa bài viết",
                        () => PostFunctionsController.editPost(context), itemBackgroundColor, colorScheme),
                // SỬA: PostFunctionsController.changeStatus
                _buildOptionItem(context, Icons.privacy_tip_outlined, "Thay đổi trạng thái",
                        () => PostFunctionsController.changeStatus(context), itemBackgroundColor, colorScheme),
              ],
              if (currentUser != null)
              // SỬA: PostFunctionsController.savePost
                _buildOptionItem(context, Icons.bookmark_border_outlined, "Lưu bài viết",
                        () => PostFunctionsController.savePost(context, _post.id), itemBackgroundColor, colorScheme),

              if (hasText)
              // SỬA: PostFunctionsController.copyText
                _buildOptionItem(context, Icons.copy_outlined, "Sao chép văn bản",
                        () => PostFunctionsController.copyText(context, _post.content), itemBackgroundColor, colorScheme),

              if (hasImage)
              // SỬA: PostFunctionsController.downloadImage
                _buildOptionItem(context, Icons.download_outlined, "Tải xuống hình ảnh",
                        () => PostFunctionsController.downloadImage(context, _post.imageUrls), itemBackgroundColor, colorScheme),

              if (isOwner)
                _buildOptionItem(context, Icons.delete_outline, "Xóa bài viết",
                    // SỬA: PostFunctionsController.handleDelete
                        () => PostFunctionsController.handleDelete(context, _post.id, onAfterDelete: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    }),
                    itemBackgroundColor, colorScheme, textColor: Colors.redAccent, iconColor: Colors.redAccent
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionItem(BuildContext context, IconData icon, String text, VoidCallback onTap, Color bgColor, ColorScheme colorScheme, {Color? textColor, Color? iconColor}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        leading: Icon(icon, color: iconColor ?? colorScheme.onSurfaceVariant),
        title: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: textColor ?? colorScheme.onSurface)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        onTap: onTap,
      ),
    );
  }
}