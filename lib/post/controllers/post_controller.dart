// post/controllers/post_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '../models/post_model.dart';
import 'package:hypergram/services/notification_service.dart'; // Import Service

class PostController {
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;

  Future<void> fetchCurrentUsername() async {
    // (Optional: NotificationService tự xử lý lấy tên rồi)
  }

  // --- LOGIC FILTER POSTS (ĐẦY ĐỦ) ---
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

      // 1. Public
      if (privacy == 'public') return true;

      // Chưa đăng nhập -> Chỉ xem public
      if (currentUserId == null) return false;

      // 2. Private
      if (privacy == 'private') {
        return authorId == currentUserId;
      }

      // 3. Followers
      if (privacy == 'followers') {
        if (authorId == currentUserId) return true; // Bài của mình
        if (!myFollowingIds.contains(authorId)) return false; // Chưa follow

        final List<dynamic>? selected = postData['selectedFollowers'];
        final List<dynamic>? excluded = postData['excludedFollowers'];

        if (selected != null && selected.isNotEmpty) {
          return selected.contains(currentUserId);
        }
        if (excluded != null && excluded.isNotEmpty) {
          return !excluded.contains(currentUserId);
        }
        return true;
      }
      return false;
    }).toList();
  }

  // --- LOGIC TOGGLE LIKE ---
  Future<void> toggleLike(BuildContext context, PostModel post, bool currentlyLiked) async {
    final localizations = AppLocalizations.of(context);
    if (currentUserId == null) {
      ToastUtil.showErrorToast(localizations.translate('loginRequiredToLikePost'));
      return;
    }

    final postRef = FirebaseFirestore.instance.collection('posts').doc(post.id);

    try {
      await postRef.update({
        'likes': currentlyLiked
            ? FieldValue.arrayRemove([currentUserId])
            : FieldValue.arrayUnion([currentUserId])
      });

      // Gửi thông báo nếu Like và không phải bài của mình
      if (!currentlyLiked && currentUserId != post.userId) {
        NotificationService.sendNotificationToUser(
          targetUserId: post.userId,
          type: 'like',
          postId: post.id,
        );
      }

    } catch (e) {
      print('Lỗi like: $e');
      if (context.mounted) ToastUtil.showErrorToast(localizations.translate('errorLikingPost'));
      rethrow;
    }
  }
}