import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/utils/toastutil.dart';

import '../models/notification_model.dart';
import '../../post/views/detail_post_view.dart';
import '../../follow/views/follow_profile_view.dart';

class NotificationController {

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // 1. STREAM: Lấy danh sách từ Firestore (Mặc định sort theo thời gian)
  Stream<QuerySnapshot> getNotificationsStream() {
    if (currentUser == null) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('notifications')
        .doc(currentUser!.uid)
        .collection('userNotifications')
        .orderBy('timestamp', descending: true) // Lấy mới nhất trước
        .limit(50)
        .snapshots();
  }

  // 2. LOGIC SẮP XẾP: CHƯA ĐỌC TRƯỚC - ĐÃ ĐỌC SAU
  List<NotificationModel> sortNotifications(List<DocumentSnapshot> docs) {
    List<NotificationModel> unread = [];
    List<NotificationModel> read = [];

    for (var doc in docs) {
      final noti = NotificationModel.fromDocument(doc);

      if (!noti.isRead) {
        unread.add(noti); // Thêm vào danh sách chưa đọc (vẫn giữ thứ tự thời gian do docs đã sort)
      } else {
        read.add(noti);   // Thêm vào danh sách đã đọc
      }
    }

    // Nối 2 danh sách: [Tất cả Chưa đọc] -> [Tất cả Đã đọc]
    return [...unread, ...read];
  }

  // 3. XỬ LÝ KHI BẤM VÀO THÔNG BÁO
  Future<void> onNotificationTap(BuildContext context, NotificationModel noti) async {
    if (currentUser == null) return;

    // A. Đánh dấu ĐÃ ĐỌC ngay lập tức (Để nó trôi xuống dưới)
    if (!noti.isRead) {
      FirebaseFirestore.instance
          .collection('notifications')
          .doc(currentUser!.uid)
          .collection('userNotifications')
          .doc(noti.id)
          .update({'isRead': true});
    }

    // B. Điều hướng (Navigation)

    // Trường hợp 1: Follow/Request -> Đến trang cá nhân người đó
    if (noti.type == 'follow' || noti.type == 'follow_request') {
      if (noti.fromUserId.isNotEmpty) {
        Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => FollowProfilePage(targetUserId: noti.fromUserId))
        );
      }
    }

    // Trường hợp 2: Like/Comment/Bài mới -> Đến chi tiết bài viết
    else if (['like', 'comment', 'new_post'].contains(noti.type)) {
      if (noti.postId != null && noti.postId!.isNotEmpty) {
        _navigateToPostDetail(context, noti.postId!);
      } else {
        ToastUtil.showErrorToast("Bài viết không tồn tại.");
      }
    }
  }

  // Helper: Tải bài viết trước khi chuyển trang để tránh lỗi màn hình trắng
  Future<void> _navigateToPostDetail(BuildContext context, String postId) async {
    try {
      // Lấy document bài viết
      final doc = await FirebaseFirestore.instance.collection('posts').doc(postId).get();

      if (context.mounted) {
        if (doc.exists && doc.data() != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetailPostPage(postSnapshot: doc)),
          );
        } else {
          ToastUtil.showErrorToast("Bài viết này đã bị xóa.");
        }
      }
    } catch (e) {
      print("Lỗi mở bài viết: $e");
      if (context.mounted) ToastUtil.showErrorToast("Lỗi kết nối.");
    }
  }
}