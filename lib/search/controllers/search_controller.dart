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
  static const int _historyLimit = 7; // Giới hạn 7 theo yêu cầu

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

  // 2. LOGIC LỊCH SỬ (ĐÃ CẬP NHẬT GIỚI HẠN 7)
  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    _model.searchHistory = prefs.getStringList(_historyKey) ?? [];
    notifyListeners();
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_historyKey, _model.searchHistory);
  }

  // Hàm lưu tên người dùng hoặc từ khóa vào lịch sử
  void addToHistory(String text) {
    if (text.trim().isEmpty) return;

    _model.searchHistory.remove(text); // Xóa nếu trùng để đưa lên đầu
    _model.searchHistory.insert(0, text);

    // Giới hạn số lượng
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
    // Không lưu lịch sử ở đây nữa, chỉ lưu khi ấn vào kết quả (theo yêu cầu)
    focusNode.unfocus();
  }

  void onHistoryItemTapped(String text) {
    searchInputController.text = text;
    _model.query = text;
    // Khi ấn vào lịch sử thì đưa nó lên đầu lại
    addToHistory(text);
    // focusNode.unfocus(); // Có thể giữ focus hoặc không tùy trải nghiệm
  }

  void animateToTab(int index) {
    tabController?.animateTo(index);
  }

  // 4. STREAMS TÌM KIẾM
  Stream<QuerySnapshot> searchUsersStream(String query, {int limit = 20}) {
    if (query.isEmpty) return const Stream.empty();

    // SỬA: Tìm theo 'username' thay vì 'username'
    return FirebaseFirestore.instance
        .collection('users')
        .where('username', isGreaterThanOrEqualTo: query)
        .where('username', isLessThan: query + 'z')
        .limit(limit)
        .snapshots();
  }

  Stream<QuerySnapshot> searchPostsStream(String query, {int limit = 20}) {
    if (query.isEmpty) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('posts')
        .where('content', isGreaterThanOrEqualTo: query)
        .where('content', isLessThan: query + 'z')
        .limit(limit)
        .snapshots();
  }

  // 5. STREAMS CHO PHẦN GỢI Ý (SUGGESTIONS)

  // Lấy user hiện tại để tính toán bạn chung
  Stream<DocumentSnapshot>? getCurrentUserStream() {
    if (currentUserId == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots();
  }

  // Lấy tất cả user để lọc
  Stream<QuerySnapshot> getAllUsersStream() {
    return FirebaseFirestore.instance.collection('users').limit(50).snapshots(); // Limit 50 để tối ưu, client sẽ lọc lấy 10
  }

  @override
  void dispose() {
    searchInputController.dispose();
    focusNode.dispose();
    tabController?.dispose();
    super.dispose();
  }
}