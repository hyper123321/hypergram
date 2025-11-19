// comment_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/stringextensions.dart';
import '/services/utils/toastutil.dart';
import '/post/models/comment_model.dart';

class CommentController with ChangeNotifier {
  late CommentModel _model;

  // Getter
  CommentModel get model => _model;
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;

  // 1. KHỞI TẠO
  void init(DocumentSnapshot<Map<String, dynamic>> doc) {
    _model = CommentModel.fromSnapshot(doc, currentUserId);
    // Không cần notifyListeners() ở đây vì đang trong initState
  }

  // 2. LOGIC LIKE (Optimistic UI)
  Future<void> toggleLike(BuildContext context) async {
    if (currentUserId == null) {
      ToastUtil.showErrorToast('loginRequiredToLikeComment'.tr(context));
      return;
    }

    // Cập nhật State cục bộ trước (để UI phản hồi ngay)
    final bool previousLiked = _model.isLiked;
    if (_model.isLiked) {
      _model.isLiked = false;
      _model.likeCount--;
    } else {
      _model.isLiked = true;
      _model.likeCount++;
    }
    notifyListeners();

    // Gọi Firestore
    try {
      await _model.reference.update({
        'likes': previousLiked
            ? FieldValue.arrayRemove([currentUserId])
            : FieldValue.arrayUnion([currentUserId])
      });
    } catch (e) {
      print("Lỗi like comment: $e");
      // Revert (hoàn tác) nếu lỗi
      if (_model.isLiked) {
        _model.isLiked = false;
        _model.likeCount--;
      } else {
        _model.isLiked = true;
        _model.likeCount++;
      }
      notifyListeners();
    }
  }

  // 3. LOGIC REPLY
  void reply(Function(String) onReplyCallback) {
    onReplyCallback(_model.username);
  }
}