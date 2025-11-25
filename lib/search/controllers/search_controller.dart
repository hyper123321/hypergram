// search/controllers/search_controller.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/search_model.dart';

class SearchController with ChangeNotifier {
  final SearchModel _model = SearchModel();
  final TextEditingController searchInputController = TextEditingController();
  final FocusNode focusNode = FocusNode();
  TabController? tabController;

  static const String _historyKey = 'search_history';
  static const int _historyLimit = 7;

  // Getters
  String get query => _model.query;
  List<String> get searchHistory => _model.searchHistory;
  String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;

  // 1. KHỞI TẠO
  void init(TickerProvider vsync) {
    tabController = TabController(length: 4, vsync: vsync);

    searchInputController.addListener(() {
      _model.query = searchInputController.text;
      notifyListeners();
    });

    _loadHistory();
  }

  // 2. LOGIC LỊCH SỬ
  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    _model.searchHistory = prefs.getStringList(_historyKey) ?? [];
    notifyListeners();
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_historyKey, _model.searchHistory);
  }

  void addToHistory(String text) {
    if (text.trim().isEmpty) return;
    _model.searchHistory.remove(text);
    _model.searchHistory.insert(0, text);

    if (_model.searchHistory.length > _historyLimit) {
      _model.searchHistory = _model.searchHistory.sublist(0, _historyLimit);
    }
    _saveHistory();
    notifyListeners();
  }

  void removeFromHistory(String text) {
    _model.searchHistory.remove(text);
    _saveHistory();
    notifyListeners();
  }

  void clearAllHistory() {
    _model.searchHistory.clear();
    _saveHistory();
    notifyListeners();
  }

  // 3. LOGIC XỬ LÝ INPUT
  void clearSearch() {
    searchInputController.clear();
    _model.query = '';
    notifyListeners();
  }

  void onSubmitted(String value) {
    // Không lưu lịch sử ở đây, chỉ lưu khi tap vào kết quả
    focusNode.unfocus();
  }

  void onHistoryItemTapped(String text) {
    searchInputController.text = text;
    _model.query = text;
    addToHistory(text);
  }

  void animateToTab(int index) {
    tabController?.animateTo(index);
  }

  // 4. STREAMS TÌM KIẾM (ĐÃ TÍCH HỢP LOGIC LỌC BLOCK)

  // Stream tìm người dùng (Có lọc chặn)
  Stream<List<DocumentSnapshot>> searchUsersStream(String query, {int limit = 20}) {
    if (query.isEmpty) return Stream.value([]);

    return FirebaseFirestore.instance
        .collection('users')
        .where('username', isGreaterThanOrEqualTo: query)
        .where('username', isLessThan: '$query\uf8ff') // Ký tự kết thúc unicode chuẩn hơn 'z'
        .limit(limit)
        .snapshots()
        .asyncMap((snapshot) async {
      if (currentUserId == null) return snapshot.docs;

      // B1: Lấy danh sách mình chặn
      final myDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
      final myData = myDoc.data();
      final List<dynamic> myBlockedList = (myData != null && myData['blockedUsers'] != null)
          ? myData['blockedUsers']
          : [];

      // B2: Lọc kết quả
      return snapshot.docs.where((doc) {
        final otherUserId = doc.id;
        // Không hiện bản thân
        if (otherUserId == currentUserId) return false;

        final otherData = doc.data(); // Firestore snapshot trả về Map<String, dynamic>
        final List<dynamic> theirBlockedList = otherData['blockedUsers'] ?? [];

        // Nếu mình chặn họ -> Ẩn
        if (myBlockedList.contains(otherUserId)) return false;

        // Nếu họ chặn mình -> Ẩn
        if (theirBlockedList.contains(currentUserId)) return false;

        return true;
      }).toList();
    });
  }

  // Stream tìm bài viết (Chưa lọc chặn ở mức query text,
  // nhưng thường bài viết cũng nên lọc theo privacy/block.
  // Tạm thời giữ nguyên query content cơ bản)
  Stream<QuerySnapshot> searchPostsStream(String query, {int limit = 20}) {
    if (query.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('posts')
        .where('content', isGreaterThanOrEqualTo: query)
        .where('content', isLessThan: '$query\uf8ff')
        .limit(limit)
        .snapshots();
  }

  // 5. STREAMS CHO PHẦN GỢI Ý (BẠN CỦA BẠN)
  Stream<DocumentSnapshot>? getCurrentUserStream() {
    if (currentUserId == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots();
  }

  // Lấy danh sách user để tính toán gợi ý (Limit 50 để tối ưu)
  Stream<QuerySnapshot> getAllUsersStream() {
    return FirebaseFirestore.instance.collection('users').limit(50).snapshots();
  }

  @override
  void dispose() {
    searchInputController.dispose();
    focusNode.dispose();
    tabController?.dispose();
    super.dispose();
  }
}