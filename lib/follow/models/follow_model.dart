// follow_model.dart

// Dùng để truyền dữ liệu vào Widget hiển thị User
class FollowUserDisplayModel {
  final String uid;
  final String username;
  final String accountType;
  final bool amIFollowing;
  final bool isPrivate;
  final bool isPending;

  FollowUserDisplayModel({
    required this.uid,
    required this.username,
    required this.accountType,
    required this.amIFollowing,
    required this.isPrivate,
    required this.isPending,
  });
}