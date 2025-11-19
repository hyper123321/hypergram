// tag_friends_model.dart

class TagFriendsModel {
  // Lưu trữ: { 'userId': 'DisplayName' }
  final Map<String, String> selectedUsers = {};

  TagFriendsModel(List<String> initiallySelectedIds) {
    // Khởi tạo map với tên tạm thời, sẽ cập nhật khi UI hiển thị
    for (var id in initiallySelectedIds) {
      selectedUsers[id] = "Đang tải...";
    }
  }

  bool isSelected(String userId) {
    return selectedUsers.containsKey(userId);
  }

  void toggle(String userId, String displayName) {
    if (selectedUsers.containsKey(userId)) {
      selectedUsers.remove(userId);
    } else {
      selectedUsers[userId] = displayName;
    }
  }
}