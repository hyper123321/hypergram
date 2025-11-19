// post_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/post/models/post_model.dart';

class PostController {
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;
  String _currentUserDisplayName = "Ai đó";

  // Khởi tạo (lấy tên user để gửi noti)
  Future<void> fetchCurrentUsername() async {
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

  // --- LOGIC LỌC BÀI VIẾT (PRIVACY FILTER) ---
  List<DocumentSnapshot<Map<String, dynamic>>> filterPosts(
      List<DocumentSnapshot<Map<String, dynamic>>> allDocs,
      List<String> myFollowingIds
      ) {
    if (allDocs.isEmpty) return [];

    return allDocs.where((doc) {
      final postData = doc.data();
      if (postData == null) return false;

      final String privacy = postData['privacy'] ?? 'public';
      final String authorId = postData['userId'];

      // 1. Public: Ai cũng xem được
      if (privacy == 'public') return true;

      // Nếu chưa đăng nhập, chỉ xem được Public
      if (currentUserId == null) return false;

      // 2. Private: Chỉ chủ bài viết xem được
      if (privacy == 'private') {
        return authorId == currentUserId;
      }

      // 3. Followers: Logic phức tạp (Selected/Excluded)
      if (privacy == 'followers') {
        // Nếu là chủ bài viết -> Xem được
        if (authorId == currentUserId) return true;

        // Nếu không follow tác giả -> Không xem được
        if (!myFollowingIds.contains(authorId)) return false;

        final List<dynamic>? selected = postData['selectedFollowers'];
        final List<dynamic>? excluded = postData['excludedFollowers'];

        // Logic whitelist (chỉ những người được chọn)
        if (selected != null && selected.isNotEmpty) {
          return selected.contains(currentUserId);
        }
        // Logic blacklist (trừ những người bị chặn)
        if (excluded != null && excluded.isNotEmpty) {
          return !excluded.contains(currentUserId);
        }
        // Mặc định là follower xem được
        return true;
      }
      return false;
    }).toList();
  }

  // --- LOGIC NOTIFICATION ---
  Future<void> _sendNotification(String targetUserId, String type, {String? postId, String? preview}) async {
    if (currentUserId == null || currentUserId == targetUserId) return;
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
      print("Lỗi gửi thông báo like: $e");
    }
  }

  // --- LOGIC LIKE ---
  Future<void> toggleLike(BuildContext context, PostModel post, bool currentlyLiked) async {
    final localizations = AppLocalizations.of(context);
    if (currentUserId == null) {
      ToastUtil.showErrorToast(localizations.translate('loginRequiredToLikePost'));
      return;
    }

    final postRef = FirebaseFirestore.instance.collection('posts').doc(post.id);

    try {
      // Update Firestore
      await postRef.update({
        'likes': currentlyLiked
            ? FieldValue.arrayRemove([currentUserId])
            : FieldValue.arrayUnion([currentUserId])
      });

      // Gửi thông báo nếu Like và không phải bài của mình
      if (!currentlyLiked && currentUserId != post.userId) {
        _sendNotification(post.userId, 'like', postId: post.id);
      }
    } catch (e) {
      print('Lỗi cập nhật like: $e');
      if (context.mounted) {
        ToastUtil.showErrorToast(localizations.translate('errorLikingPost'));
      }
      // Ném lỗi để View revert lại state nếu cần (nhưng StreamBuilder sẽ tự lo)
      rethrow;
    }
  }
}