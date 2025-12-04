// follow/views/follow_profile_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '../../post/views/list_post_view.dart';
import '../controllers/follow_profile_controller.dart';
import '../models/follow_profile_model.dart';
import 'follow_otheruser_view.dart';
import 'follow_view.dart';

class FollowProfilePage extends StatefulWidget {
  final String targetUserId;
  final String? focusPostId;

  const FollowProfilePage({Key? key, required this.targetUserId, this.focusPostId}) : super(key: key);

  @override
  State<FollowProfilePage> createState() => _FollowProfilePageState();
}

class _FollowProfilePageState extends State<FollowProfilePage> {
  late FollowProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FollowProfileController(widget.targetUserId);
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
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _controller.getTargetProfileStream(),
          builder: (context, userDocSnapshot) {
            if (userDocSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (userDocSnapshot.hasError || !userDocSnapshot.hasData || !userDocSnapshot.data!.exists) {
              return Center(child: Text(localizations.translate('errorLoadUserProfile')));
            }

            final profile = FollowProfileModel.fromMap(userDocSnapshot.data!.data()!, widget.targetUserId);

            return RefreshIndicator(
              onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); if (mounted) setState(() {}); },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                children: [
                  _buildProfileHeader(context, profile, colorScheme, localizations),
                  const SizedBox(height: 24),
                  if (profile.bio.isNotEmpty)
                    Text(
                      profile.bio,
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
                      localizations.translate('noBioForThisUser'),
                      style: const TextStyle(fontSize: 14, color: Colors.grey, fontStyle: FontStyle.italic),
                      textAlign: TextAlign.left,
                    ),
                  const SizedBox(height: 24),

                  _buildActionButtons(context, profile, localizations, colorScheme),

                  const Divider(height: 40, thickness: 1),
                  _buildPostList(context, profile, localizations),
                ],
              ),
            );
          }
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, FollowProfileModel profile, ColorScheme colorScheme, AppLocalizations localizations) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 42,
          backgroundColor: colorScheme.primaryContainer,
          backgroundImage: profile.avatarUrl.isNotEmpty ? NetworkImage(profile.avatarUrl) : null,
          child: profile.avatarUrl.isEmpty
              ? Text(
            profile.username.isNotEmpty ? profile.username.substring(0, 1).toUpperCase() : '?',
            style: TextStyle(fontSize: 36, color: colorScheme.onPrimaryContainer),
          )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                        profile.username,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis
                    ),
                  ),
                  if (profile.isPrivate)
                    const Padding(
                      padding: EdgeInsets.only(left: 6.0),
                      child: Icon(Icons.lock_outline, size: 16.0, color: Colors.grey),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Material(
                color: colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: colorScheme.outline.withOpacity(0.15)),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(child: _buildStatButton(value: profile.followerCount.toString(), label: localizations.translate('followers'), onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => FollowOtherUserPage(userId: profile.uid, initialTabIndex: 0)));
                        })),
                        VerticalDivider(width: 1, thickness: 1, color: Colors.grey.withOpacity(0.3), indent: 8, endIndent: 8),
                        Expanded(child: _buildStatButton(value: profile.followingCount.toString(), label: localizations.translate('following'), onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => FollowOtherUserPage(userId: profile.uid, initialTabIndex: 1)));
                        })),
                        VerticalDivider(width: 1, thickness: 1, color: Colors.grey.withOpacity(0.3), indent: 8, endIndent: 8),
                        Expanded(child: _buildStatButton(value: profile.totalLikes.toString(), label: localizations.translate('likes'), onTap: () {})),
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
                if (amIFollowing) { followButtonText = localizations.translate('unfollow'); }
                else if (profile.isPrivate && isPending) { followButtonText = 'Yêu cầu đã gửi'; }
                else { followButtonText = localizations.translate('follow'); }

                return Row(children: [
                  Expanded(child: ElevatedButton.icon(onPressed: () => _controller.toggleFollow(context, profile.accountType, amIFollowing), icon: Icon(amIFollowing ? Icons.check : Icons.person_add_alt_1_outlined), label: Text(followButtonText), style: ElevatedButton.styleFrom(backgroundColor: (amIFollowing || isPending) ? colorScheme.surfaceVariant : colorScheme.primary, foregroundColor: (amIFollowing || isPending) ? colorScheme.onSurfaceVariant : colorScheme.onPrimary, padding: const EdgeInsets.symmetric(vertical: 10), textStyle: const TextStyle(fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0))))),
                  const SizedBox(width: 16),

                  Expanded(child: ElevatedButton.icon(
                      onPressed: () => _controller.navigateToChat(context, profile.username),
                      icon: const Icon(Icons.message_outlined),
                      label: Text(localizations.translate('messages')),
                      style: ElevatedButton.styleFrom(backgroundColor: colorScheme.surfaceVariant, foregroundColor: colorScheme.onSurfaceVariant, padding: const EdgeInsets.symmetric(vertical: 10), textStyle: const TextStyle(fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)))
                  )),
                ]);
              });
        });
  }

  Widget _buildPostList(BuildContext context, FollowProfileModel profile, AppLocalizations localizations) {
    return StreamBuilder<DocumentSnapshot>(stream: _controller.getCurrentUserStream(), builder: (context, currentUserSnapshot) {
      bool amIFollowing = false; if (currentUserSnapshot.hasData && currentUserSnapshot.data!.exists) { final myFollowingIds = List<String>.from((currentUserSnapshot.data!.data() as Map<String, dynamic>?)?['friends'] ?? []); amIFollowing = myFollowingIds.contains(profile.uid); }
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _controller.getTargetPostsStream(amIFollowing), builder: (context, postSnapshot) {
        if (postSnapshot.connectionState == ConnectionState.waiting) return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
        if (postSnapshot.hasError) return Center(child: Text(localizations.translate('errorLoadPosts')));
        List<DocumentSnapshot<Map<String, dynamic>>> friendPostDocs = postSnapshot.data?.docs ?? [];
        if (amIFollowing && _controller.currentUserId != null) {
          friendPostDocs = friendPostDocs.where((doc) {
            final postData = doc.data()!; final String privacy = postData['privacy'];
            if (privacy == 'public') return true;
            if (privacy == 'followers') { final List<dynamic>? selected = postData['selectedFollowers']; final List<dynamic>? excluded = postData['excludedFollowers']; if (selected != null && selected.isNotEmpty) return selected.contains(_controller.currentUserId); if (excluded != null && excluded.isNotEmpty) return !excluded.contains(_controller.currentUserId); return true; }
            return false;
          }).toList();
        }
        if (friendPostDocs.isEmpty) { return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(localizations.translate('postsCount', {'count': '0'}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)), const SizedBox(height: 16), Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 32.0), child: Text(localizations.translate('thisUserHasNoPosts'))))]); }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(localizations.translate('postsCount', {'count': friendPostDocs.length.toString()}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          ListView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: friendPostDocs.length, itemBuilder: (context, index) { return PostItem(postSnapshot: friendPostDocs[index]); })
        ]);
      });
    });
  }

  Widget _buildStatButton({required String value, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(value, style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11.0, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
