// profile/views/profile_view.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '/services/localization/applocalizations.dart';
import '../../post/views/list_post_view.dart';
import '../../search/views/search_view.dart';
import '../controllers/profile_controller.dart';
import '../models/profile_model.dart';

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

        // --- CẤU HÌNH SIZE ICON CHUNG (Cho nút Back) ---
        iconTheme: const IconThemeData(size: 28.0),
        actionsIconTheme: const IconThemeData(size: 28.0),
        // ----------------------------------------------

        actions: [
          // --- NÚT TÌM KIẾM (Size 28) ---
          IconButton(
            icon: const Icon(Icons.search, size: 28.0),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchPage()));
            },
            tooltip: localizations.translate('search'),
          ),

          // --- NÚT MENU (Size 28) ---
          IconButton(
            icon: const Icon(Icons.menu, size: 28.0),
            onPressed: () => _controller.navigateToOptions(context),
            tooltip: localizations.translate('options'),
          ),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: _controller.authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (authSnapshot.hasError) {
            return Center(child: Text(localizations.translate('errorAuthCheck')));
          }

          if (authSnapshot.hasData) {
            final user = authSnapshot.data!;
            return _buildUserProfileBody(context, user, localizations);
          }
          else {
            return _buildGuestView(context, localizations);
          }
        },
      ),
    );
  }

  Widget _buildUserProfileBody(BuildContext context, User user, AppLocalizations localizations) {
    final colorScheme = Theme.of(context).colorScheme;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _controller.getUserProfileStream(user.uid),
      builder: (context, userDocSnapshot) {
        if (userDocSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 3)));
        }

        if (userDocSnapshot.hasError || !userDocSnapshot.hasData || !userDocSnapshot.data!.exists) {
          return const Center(child: Text("Đang tải thông tin..."));
        }

        final userProfile = UserProfile.fromMap(
            userDocSnapshot.data!.data()!,
            user.uid,
            user.email
        );

        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // 1. HEADER (Avatar + Tên + Stats Box)
            _buildHeader(context, userProfile, localizations, colorScheme),

            const SizedBox(height: 24),

            // 2. BIO
            if (userProfile.bio.isNotEmpty)
              Text(
                userProfile.bio,
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.left,
              )
            else
              Text(
                localizations.translate('noBio'),
                style: const TextStyle(fontSize: 14, color: Colors.grey, fontStyle: FontStyle.italic),
              ),

            const SizedBox(height: 24),

            // 3. NÚT BẤM (USER ĐÃ ĐĂNG NHẬP)
            Row(
              children: [
                // Nút Chỉnh sửa
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _controller.navigateToEditProfile(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.surfaceVariant,
                      foregroundColor: colorScheme.onSurfaceVariant,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 0),
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Chỉnh sửa", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  ),
                ),

                const SizedBox(width: 12),

                // Nút Đăng bài
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _controller.navigateToCreatePost(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 0),
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Đăng bài", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  ),
                ),
              ],
            ),

            const Divider(height: 40, thickness: 1),

            // 4. DANH SÁCH BÀI VIẾT
            _buildUserPosts(context, user.uid, localizations),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, UserProfile userProfile, AppLocalizations localizations, ColorScheme colorScheme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Avatar
        CircleAvatar(
          radius: 42,
          backgroundColor: colorScheme.primaryContainer,
          backgroundImage: userProfile.avatarUrl.isNotEmpty ? NetworkImage(userProfile.avatarUrl) : null,
          child: userProfile.avatarUrl.isEmpty
              ? Text(
            userProfile.username.isNotEmpty ? userProfile.username.substring(0, 1).toUpperCase() : '?',
            style: TextStyle(fontSize: 36, color: colorScheme.onPrimaryContainer),
          )
              : null,
        ),
        const SizedBox(width: 16),

        // Thông tin bên phải
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tên hiển thị
              Row(
                children: [
                  Flexible(
                    child: Text(
                        userProfile.username,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis
                    ),
                  ),
                  if (userProfile.isPrivate)
                    const Padding(
                      padding: EdgeInsets.only(left: 6.0),
                      child: Icon(Icons.lock_outline, size: 16.0, color: Colors.grey),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // KHUNG THÔNG SỐ (STATS BOX)
              Material(
                color: colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outline.withOpacity(0.15)),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(child: _buildStatButton(value: userProfile.followerCount.toString(), label: localizations.translate('followers'), onTap: () => _controller.navigateToFollowPage(context, 0))),
                        VerticalDivider(width: 1, thickness: 1, color: Colors.grey.withOpacity(0.3), indent: 8, endIndent: 8),
                        Expanded(child: _buildStatButton(value: userProfile.followingCount.toString(), label: localizations.translate('following'), onTap: () => _controller.navigateToFollowPage(context, 1))),
                        VerticalDivider(width: 1, thickness: 1, color: Colors.grey.withOpacity(0.3), indent: 8, endIndent: 8),
                        Expanded(child: _buildStatButton(value: userProfile.totalLikes.toString(), label: localizations.translate('likes'), onTap: () {})),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatButton({required String value, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              value,
              style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 11.0, color: Colors.grey),
            ),
          ],
        ),
      ),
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

  // --- GIAO DIỆN KHÁCH (GUEST) ---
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
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                localizations.translate('loginPrompt'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),

              const SizedBox(height: 24),

              Row(
                children: [
                  // 1. Nút Đăng nhập (Primary - Trái)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _controller.navigateToLogin(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 0),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(localizations.translate('login'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // 2. Nút Đăng ký (Secondary - Phải)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _controller.navigateToRegister(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.surfaceVariant,
                        foregroundColor: colorScheme.onSurfaceVariant,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 0),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(localizations.translate('register'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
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