// follow_profile_model.dart
class FollowProfileModel {
  final String uid;
  final String displayName;
  final String bio;
  final String avatarUrl;
  final int followerCount;
  final int followingCount;
  final int totalLikes;
  final String accountType;
  final bool isPrivate;

  FollowProfileModel({
    required this.uid,
    required this.displayName,
    required this.bio,
    required this.avatarUrl,
    required this.followerCount,
    required this.followingCount,
    required this.totalLikes,
    required this.accountType,
    required this.isPrivate,
  });

  // Factory để tạo từ Firestore Document
  factory FollowProfileModel.fromMap(Map<String, dynamic> data, String uid) {
    return FollowProfileModel(
      uid: uid,
      displayName: data['displayName'] ?? 'Người dùng',
      bio: data['bio'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
      followerCount: data['followerCount'] ?? 0,
      followingCount: (data['friends'] as List?)?.length ?? 0,
      totalLikes: data['totalLikes'] ?? 0,
      accountType: data['accountType'] ?? 'public',
      isPrivate: data['accountType'] == 'private',
    );
  }
}