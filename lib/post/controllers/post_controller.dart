// post/controllers/post_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '../models/post_model.dart';
import 'package:hypergram/services/notification_service.dart';

class PostController with ChangeNotifier {
  // --- STATE QUẢN LÝ DANH SÁCH ---
  List<DocumentSnapshot<Map<String, dynamic>>> _posts = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  DocumentSnapshot? _lastDocument;
  static const int _limit = 10;

  List<String> _myFollowingIds = [];

  // Getters
  List<DocumentSnapshot<Map<String, dynamic>>> get posts => _posts;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;

  // --- HÀM BỊ THIẾU: fetchCurrentUsername ---
  // Hàm này có thể dùng để lấy tên user hiện tại nếu cần hiển thị ở đâu đó
  // hoặc để cache lại cho việc gửi noti nhanh hơn.
  Future<void> fetchCurrentUsername() async {
    // Hiện tại NotificationService đã tự xử lý việc lấy tên người gửi.
    // Hàm này để giữ tương thích nếu View có gọi.
    // Có thể mở rộng logic tại đây nếu muốn lưu tên vào biến local.
  }
  // -------------------------------------------

  // 1. KHỞI TẠO DỮ LIỆU
  Future<void> initPosts() async {
    // if (currentUserId == null) return; // Tùy chọn: Chặn nếu chưa login

    _isLoading = true;
    notifyListeners();

    try {
      if (currentUserId != null) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
        if (userDoc.exists) {
          _myFollowingIds = List<String>.from(userDoc.data()?['friends'] ?? []);
        }
      } else {
        _myFollowingIds = [];
      }

      Query<Map<String, dynamic>> query = FirebaseFirestore.instance
          .collection('posts')
          .orderBy('createdAt', descending: true)
          .limit(_limit);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;
        _posts = _filterPosts(snapshot.docs);
      } else {
        _hasMore = false;
      }
    } catch (e) {
      print("Lỗi tải bài viết: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 2. TẢI THÊM
  Future<void> loadMorePosts() async {
    if (_isLoadingMore || !_hasMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      Query<Map<String, dynamic>> query = FirebaseFirestore.instance
          .collection('posts')
          .orderBy('createdAt', descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_limit);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;
        List<DocumentSnapshot<Map<String, dynamic>>> newPosts = _filterPosts(snapshot.docs);
        _posts.addAll(newPosts);

        if (snapshot.docs.length < _limit) _hasMore = false;
      } else {
        _hasMore = false;
      }
    } catch (e) {
      print("Lỗi tải thêm bài: $e");
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  // 3. LÀM MỚI
  Future<void> refreshPosts() async {
    _posts.clear();
    _lastDocument = null;
    _hasMore = true;
    await initPosts();
  }

  // --- HELPER: LỌC BÀI VIẾT ---
  List<DocumentSnapshot<Map<String, dynamic>>> _filterPosts(List<DocumentSnapshot<Map<String, dynamic>>> docs) {
    return docs.where((doc) {
      final postData = doc.data();
      if (postData == null) return false;

      final String privacy = postData['privacy'] ?? 'public';
      final String authorId = postData['userId'];

      if (privacy == 'public') return true;
      if (currentUserId == null) return false;
      if (privacy == 'private') return authorId == currentUserId;

      if (privacy == 'followers') {
        if (authorId == currentUserId) return true;
        if (!_myFollowingIds.contains(authorId)) return false;

        final List<dynamic>? selected = postData['selectedFollowers'];
        final List<dynamic>? excluded = postData['excludedFollowers'];

        if (selected != null && selected.isNotEmpty) return selected.contains(currentUserId);
        if (excluded != null && excluded.isNotEmpty) return !excluded.contains(currentUserId);
        return true;
      }
      return false;
    }).toList();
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
      await postRef.update({
        'likes': currentlyLiked
            ? FieldValue.arrayRemove([currentUserId])
            : FieldValue.arrayUnion([currentUserId])
      });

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
    }
  }
}