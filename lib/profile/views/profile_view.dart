// profile_view.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart'; // Nếu bạn muốn dùng provider sau này, hiện tại dùng trực tiếp controller

import '/services/localization/applocalizations.dart';
import '/post/views/list_post_view.dart'; // Để dùng widget PostItem
import '/profile/controllers/profile_controller.dart';
import '/profile/models/profile_model.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ProfileController();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          localizations.translate('profile'),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => _controller.navigateToOptions(context),
            tooltip: localizations.translate('options'),
          ),
        ],
      ),
      // 1. Stream Auth: Kiểm tra đăng nhập
      body: StreamBuilder<User?>(
        stream: _controller.authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (authSnapshot.hasError) {
            return Center(child: Text(localizations.translate('errorAuthCheck')));
          }

          // Đã đăng nhập
          if (authSnapshot.hasData) {
            final user = authSnapshot.data!;
            return _buildUserProfileBody(context, user, localizations);
          }
          // Chưa đăng nhập
          else {
            return _buildGuestView(context, localizations);
          }
        },
      ),
    );
  }

  // --- UI KHI ĐÃ ĐĂNG NHẬP ---
  Widget _buildUserProfileBody(BuildContext context, User user, AppLocalizations localizations) {
    final colorScheme = Theme.of(context).colorScheme;

    // 2. Stream User Data: Lấy thông tin profile
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _controller.getUserProfileStream(user.uid),
      builder: (context, userDocSnapshot) {
        if (userDocSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3)));
        }

        // Nếu lỗi hoặc không có data, dùng model mặc định từ Auth User
        if (userDocSnapshot.hasError || !userDocSnapshot.hasData || !userDocSnapshot.data!.exists) {
          // Có thể hiển thị UI loading hoặc UI user cơ bản
          return const Center(child: Text("Đang tải thông tin..."));
        }

        // Convert Data sang Model
        final userProfile = UserProfile.fromMap(
            userDocSnapshot.data!.data()!,
            user.uid,
            user.email
        );

        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Phần Header (Avatar, tên, stats)
            _buildHeader(context, userProfile, localizations, colorScheme),

            const SizedBox(height: 16),

            // Bio
            Text(
                userProfile.bio.isNotEmpty ? userProfile.bio : localizations.translate('noBio'),
                style: TextStyle(
                    fontSize: 14,
                    color: userProfile.bio.isNotEmpty ? colorScheme.onSurfaceVariant : Colors.grey,
                    fontStyle: userProfile.bio.isEmpty ? FontStyle.italic : FontStyle.normal
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis
            ),

            const SizedBox(height: 20),

            // Nút Edit Profile
            ElevatedButton(
              onPressed: () => _controller.navigateToEditProfile(context),
              style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  textStyle: const TextStyle(fontWeight: FontWeight.w600)
              ),
              child: Text(localizations.translate('editProfile')),
            ),

            const Divider(height: 40, thickness: 1),

            // 3. Stream Posts: Lấy danh sách bài viết
            _buildUserPosts(context, user.uid, localizations),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, UserProfile userProfile, AppLocalizations localizations, ColorScheme colorScheme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar
        Expanded(
          flex: 25,
          child: CircleAvatar(
            radius: 45,
            backgroundColor: colorScheme.primaryContainer,
            backgroundImage: userProfile.avatarUrl.isNotEmpty ? NetworkImage(userProfile.avatarUrl) : null,
            child: userProfile.avatarUrl.isEmpty
                ? Text(
              userProfile.displayName.isNotEmpty ? userProfile.displayName.substring(0, 1).toUpperCase() : '?',
              style: TextStyle(fontSize: 40, color: colorScheme.onPrimaryContainer),
            )
                : null,
          ),
        ),
        const SizedBox(width: 16),
        // Stats
        Expanded(
          flex: 75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                        userProfile.displayName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis
                    ),
                  ),
                  if (userProfile.isPrivate)
                    const Padding(
                      padding: EdgeInsets.only(left: 8.0),
                      child: Icon(Icons.lock_outline, size: 16.0, color: Colors.grey),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => _controller.navigateToFollowPage(context, 0),
                    child: _buildStatColumn(userProfile.followerCount.toString(), localizations.translate('followers')),
                  ),
                  InkWell(
                    onTap: () => _controller.navigateToFollowPage(context, 1),
                    child: _buildStatColumn(userProfile.followingCount.toString(), localizations.translate('following')),
                  ),
                  _buildStatColumn(userProfile.totalLikes.toString(), localizations.translate('likes')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserPosts(BuildContext context, String uid, AppLocalizations localizations) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _controller.getUserPostsStream(uid),
      builder: (context, postSnapshot) {
        if (postSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
        }
        if (postSnapshot.hasError) {
          return Center(child: Text(localizations.translate('errorLoadPosts')));
        }

        final userPostDocs = postSnapshot.data?.docs ?? [];

        if (userPostDocs.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(localizations.translate('postsCount', {'count': '0'}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 32.0), child: Text(localizations.translate('youHaveNoPosts')))),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(localizations.translate('postsCount', {'count': userPostDocs.length.toString()}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: userPostDocs.length,
              itemBuilder: (context, index) {
                return PostItem(postSnapshot: userPostDocs[index]);
              },
            )
          ],
        );
      },
    );
  }

  Widget _buildStatColumn(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(value, style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold)),
        Container(
          margin: const EdgeInsets.only(top: 4.0),
          child: Text(label, style: const TextStyle(fontSize: 13.0, color: Colors.grey)),
        ),
      ],
    );
  }

  // --- UI KHI CHƯA ĐĂNG NHẬP (GUEST) ---
  Widget _buildGuestView(BuildContext context, AppLocalizations localizations) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color notLoggedInBoxColor = isLightMode
        ? Colors.white.withOpacity(0.9)
        : Colors.grey[900]!.withOpacity(0.9);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          decoration: BoxDecoration(
            color: notLoggedInBoxColor,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.person, size: 50, color: colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                localizations.translate('youAreNotLoggedIn'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                localizations.translate('loginPrompt'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _controller.navigateToLogin(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: Text(localizations.translate('login')),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _controller.navigateToRegister(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      child: Text(localizations.translate('register')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}