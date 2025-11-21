// search_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/search/models/search_model.dart';

class SearchController with ChangeNotifier {
  final SearchModel _model = SearchModel();
  final TextEditingController searchInputController = TextEditingController();
  final FocusNode focusNode = FocusNode();
  TabController? tabController;

  // Getters
  String get query => _model.query;

  // 1. KHỞI TẠO
  void init(TickerProvider vsync) {
    // 4 Tab: Tất cả, Người, Bài viết, Ảnh
    tabController = TabController(length: 4, vsync: vsync);

    searchInputController.addListener(() {
      _model.query = searchInputController.text;
      notifyListeners(); // Cập nhật UI khi text thay đổi
    });
  }

  // 2. LOGIC XỬ LÝ INPUT
  void clearSearch() {
    searchInputController.clear();
    focusNode.unfocus();
    _model.query = '';
    notifyListeners();
  }

  void onSubmitted(String value) {
    focusNode.unfocus();
  }

  void animateToTab(int index) {
    tabController?.animateTo(index);
  }

  // 3. STREAMS TÌM KIẾM (LOGIC QUAN TRỌNG)

  // Tìm người dùng theo tên hiển thị
  Stream<QuerySnapshot> searchUsersStream(String query, {int limit = 20}) {
    if (query.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .where('displayName', isGreaterThanOrEqualTo: query)
        .where('displayName', isLessThan: query + 'z')
        .limit(limit)
        .snapshots();
  }

  // Tìm bài viết theo nội dung
  Stream<QuerySnapshot> searchPostsStream(String query, {int limit = 20}) {
    if (query.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('posts')
        .where('content', isGreaterThanOrEqualTo: query)
        .where('content', isLessThan: query + 'z')
        .limit(limit)
        .snapshots();
  }

  @override
  void dispose() {
    searchInputController.dispose();
    focusNode.dispose();
    tabController?.dispose();
    super.dispose();
  }
}