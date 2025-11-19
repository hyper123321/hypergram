// profile_model.dart
class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String bio;
  final String avatarUrl;
  final int followerCount;
  final int followingCount;
  final int totalLikes;
  final bool isPrivate;

  UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.bio,
    required this.avatarUrl,
    required this.followerCount,
    required this.followingCount,
    required this.totalLikes,
    required this.isPrivate,
  });

  // Factory method để tạo object từ Firestore data
  factory UserProfile.fromMap(Map<String, dynamic> data, String uid, String? authEmail) {
    return UserProfile(
      uid: uid,
      email: data['email'] ?? authEmail ?? '',
      // Logic fallback: displayName -> email prefix -> 'User'
      displayName: data['displayName'] ?? authEmail?.split('@')[0] ?? 'User',
      bio: data['bio'] ?? '',
      avatarUrl: data['avatarUrl'] ?? '',
      followerCount: data['followerCount'] ?? 0,
      // 'friends' là danh sách following
      followingCount: (data['friends'] as List?)?.length ?? 0,
      totalLikes: data['totalLikes'] ?? 0,
      isPrivate: data['accountType'] == 'private',
    );
  }
}