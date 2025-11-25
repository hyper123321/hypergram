// search/models/search_model.dart

class SearchModel {
  String query;
  List<String> searchHistory; // Danh sách lịch sử

  SearchModel({
    this.query = '',
    this.searchHistory = const [],
  });
}