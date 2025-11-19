// select_follow_model.dart

class SelectFollowModel {
  final String selectionType; // 'selected' hoặc 'excluded'
  Set<String> selectedIds; // Dùng Set để không trùng lặp và tìm kiếm nhanh

  SelectFollowModel({
    required this.selectionType,
    required List<String> initialIds,
  }) : selectedIds = initialIds.toSet();

  // Toggle: Nếu có thì xóa, chưa có thì thêm
  void toggle(String userId) {
    if (selectedIds.contains(userId)) {
      selectedIds.remove(userId);
    } else {
      selectedIds.add(userId);
    }
  }

  bool isSelected(String userId) {
    return selectedIds.contains(userId);
  }
}