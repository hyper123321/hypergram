// follow_profile_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/post/views/list_post_view.dart';
import '/services/localization/applocalizations.dart';

import '/follow/controllers/follow_profile_controller.dart';
import '/follow/models/follow_profile_model.dart';

class FollowProfilePage extends StatefulWidget {
  final String targetUserId; // ID của người cần xem
  final String? focusPostId; // <--- 1. THÊM DÒNG NÀY (ID bài viết cần đưa lên đầu)

  const FollowProfilePage({
    Key? key,
    required this.targetUserId,
    this.focusPostId, // <--- 2. THÊM VÀO CONSTRUCTOR
  }) : super(key: key);

  @override
  State<FollowProfilePage> createState() => _FollowProfilePageState();
}

class _FollowProfilePageState extends State<FollowProfilePage> {
  late FollowProfileController _controller;

  @override
  void initState() {
    super.initState();
    // Khởi tạo controller với ID của người cần xem
    _controller = FollowProfileController(widget.targetUserId);
    _controller.fetchCurrentUsername();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      // STREAM 1: Lấy thông tin Target User
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _controller.getTargetProfileStream(),
        builder: (context, userDocSnapshot) {
          if (userDocSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (userDocSnapshot.hasError || !userDocSnapshot.hasData || !userDocSnapshot.data!.exists) {
            return Center(child: Text(localizations.translate('errorLoadUserProfile')));
          }

          // Tạo model từ dữ liệu Firestore
          final profile = FollowProfileModel.fromMap(
              userDocSnapshot.data!.data()!,
              widget.targetUserId
          );

          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(seconds: 1));
              if (mounted) setState(() {});
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              children: [
                // 1. HEADER PROFILE
                _buildProfileHeader(context, profile, colorScheme, localizations),

                const SizedBox(height: 16),

                // 2. BIO
                Text(
                    profile.bio.isNotEmpty ? profile.bio : localizations.translate('noBioForThisUser'),
                    style: TextStyle(
                        fontSize: 14,
                        color: profile.bio.isNotEmpty ? colorScheme.onSurfaceVariant : Colors.grey,
                        fontStyle: profile.bio.isEmpty ? FontStyle.italic : FontStyle.normal
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis
                ),

                const SizedBox(height: 20),

                // 3. ACTION BUTTONS
                _buildActionButtons(context, profile, localizations, colorScheme),

                const Divider(height: 40, thickness: 1),

                // 4. POSTS LIST
                _buildPostList(context, profile, localizations),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- UI HELPERS ---

  Widget _buildProfileHeader(BuildContext context, FollowProfileModel profile, ColorScheme colorScheme, AppLocalizations localizations) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 25,
          child: CircleAvatar(
            radius: 45,
            backgroundColor: colorScheme.primaryContainer,
            backgroundImage: profile.avatarUrl.isNotEmpty ? NetworkImage(profile.avatarUrl) : null,
            child: profile.avatarUrl.isEmpty
                ? Text(
              profile.displayName.isNotEmpty ? profile.displayName.substring(0, 1).toUpperCase() : '?',
              style: TextStyle(fontSize: 40, color: colorScheme.onPrimaryContainer),
            )
                : null,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                        profile.displayName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis
                    ),
                  ),
                  if (profile.isPrivate)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Icon(Icons.lock_outline, size: 16.0, color: Colors.grey),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatColumn(profile.followingCount.toString(), localizations.translate('following')),
                  _buildStatColumn(profile.followerCount.toString(), localizations.translate('followers')),
                  _buildStatColumn(profile.totalLikes.toString(), localizations.translate('likes')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, FollowProfileModel profile, AppLocalizations localizations, ColorScheme colorScheme) {
    return StreamBuilder<DocumentSnapshot>(
        stream: _controller.getCurrentUserStream(),
        builder: (context, currentUserSnapshot) {
          List<String> myFollowingIds = [];
          if (currentUserSnapshot.hasData && currentUserSnapshot.data!.exists) {
            myFollowingIds = List<String>.from((currentUserSnapshot.data!.data() as Map<String, dynamic>?)?['friends'] ?? []);
          }

          final bool amIFollowing = myFollowingIds.contains(profile.uid);

          return StreamBuilder<QuerySnapshot>(
              stream: _controller.getPendingRequestStream(),
              builder: (context, pendingRequestSnapshot) {
                final bool isPending = (pendingRequestSnapshot.data?.docs ?? []).isNotEmpty;

                String followButtonText;
                if (amIFollowing) {
                  followButtonText = localizations.translate('unfollow');
                } else if (profile.isPrivate && isPending) {
                  followButtonText = 'Yêu cầu đã gửi';
                } else {
                  followButtonText = localizations.translate('follow');
                }

                return Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _controller.toggleFollow(context, profile.accountType, amIFollowing),
                        icon: Icon(amIFollowing ? Icons.check : Icons.person_add_alt_1_outlined),
                        label: Text(followButtonText),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (amIFollowing || isPending) ? colorScheme.surfaceVariant : colorScheme.primary,
                          foregroundColor: (amIFollowing || isPending) ? colorScheme.onSurfaceVariant : colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // TODO: Mở trang nhắn tin
                        },
                        icon: const Icon(Icons.message_outlined),
                        label: Text(localizations.translate('messages')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.surfaceVariant,
                          foregroundColor: colorScheme.onSurfaceVariant,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                );
              }
          );
        }
    );
  }

  Widget _buildPostList(BuildContext context, FollowProfileModel profile, AppLocalizations localizations) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _controller.getCurrentUserStream(),
      builder: (context, currentUserSnapshot) {
        bool amIFollowing = false;
        if (currentUserSnapshot.hasData && currentUserSnapshot.data!.exists) {
          final myFollowingIds = List<String>.from((currentUserSnapshot.data!.data() as Map<String, dynamic>?)?['friends'] ?? []);
          amIFollowing = myFollowingIds.contains(profile.uid);
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _controller.getTargetPostsStream(amIFollowing),
          builder: (context, postSnapshot) {
            if (postSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
            }
            if (postSnapshot.hasError) {
              return Center(child: Text(localizations.translate('errorLoadPosts')));
            }

            // --- 3. LOGIC SẮP XẾP LẠI LIST POST ---
            // Phải dùng List.from để tạo ra một danh sách mới có thể chỉnh sửa được
            List<DocumentSnapshot<Map<String, dynamic>>> friendPostDocs = List.from(postSnapshot.data?.docs ?? []);

            // Lọc riêng tư
            if (amIFollowing && _controller.currentUserId != null) {
              friendPostDocs = friendPostDocs.where((doc) {
                final postData = doc.data()!;
                final String privacy = postData['privacy'];
                if (privacy == 'public') return true;
                if (privacy == 'followers') {
                  final List<dynamic>? selected = postData['selectedFollowers'];
                  final List<dynamic>? excluded = postData['excludedFollowers'];
                  if (selected != null && selected.isNotEmpty) return selected.contains(_controller.currentUserId);
                  if (excluded != null && excluded.isNotEmpty) return !excluded.contains(_controller.currentUserId);
                  return true;
                }
                return false;
              }).toList();
            }

            // -> LOGIC ĐƯA BÀI ĐƯỢC CHỌN LÊN ĐẦU
            if (widget.focusPostId != null && friendPostDocs.isNotEmpty) {
              final index = friendPostDocs.indexWhere((doc) => doc.id == widget.focusPostId);
              if (index != -1) {
                final targetPost = friendPostDocs.removeAt(index);
                friendPostDocs.insert(0, targetPost);
              }
            }
            // --------------------------------------

            if (friendPostDocs.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(localizations.translate('postsCount', {'count': '0'}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 32.0), child: Text(localizations.translate('thisUserHasNoPosts')))),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(localizations.translate('postsCount', {'count': friendPostDocs.length.toString()}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: friendPostDocs.length,
                  itemBuilder: (context, index) {
                    return PostItem(postSnapshot: friendPostDocs[index]);
                  },
                )
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStatColumn(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          value,
          style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
        ),
        Container(
          margin: const EdgeInsets.only(top: 4.0),
          child: Text(
            label,
            style: const TextStyle(fontSize: 13.0, color: Colors.grey),
          ),
        ),
      ],
    );
  }
}