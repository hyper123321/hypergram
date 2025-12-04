import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:hypergram/services/localization/applocalizations.dart';
import '../controllers/follow_otheruser_controller.dart';
import 'follow_profile_view.dart';
import '../../search/views/search_view.dart';

class FollowOtherUserPage extends StatelessWidget {
  final String userId;
  final int initialTabIndex;

  const FollowOtherUserPage({
    Key? key,
    required this.userId,
    required this.initialTabIndex,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => FollowOtherUserController(userId),
      child: _FollowOtherUserView(initialTabIndex: initialTabIndex, userId: userId),
    );
  }
}

class _FollowOtherUserView extends StatefulWidget {
  final int initialTabIndex;
  final String userId;
  const _FollowOtherUserView({Key? key, required this.initialTabIndex, required this.userId}) : super(key: key);

  @override
  State<_FollowOtherUserView> createState() => _FollowOtherUserViewState();
}

class _FollowOtherUserViewState extends State<_FollowOtherUserView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(() => setState(() {})); // Rebuild on tab change to update UI
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FollowOtherUserController>().init();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FollowOtherUserController>();
    final colorScheme = Theme.of(context).colorScheme;
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(controller.username, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, size: 28.0),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchPage()));
            },
            tooltip: 'Tìm kiếm',
          ),
        ],
      ),
      body: Column(
        children: [
           _buildTabBar(context, colorScheme, controller.followers.length, controller.following.length, localizations),
          Expanded(
            child: controller.isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildUserList(controller.followers, controller, 'Followers'),
                      _buildUserList(controller.following, controller, 'Following'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

   Widget _buildTabBar(BuildContext context, ColorScheme colorScheme, int followerCount, int followingCount, AppLocalizations localizations) {
    return Container(
      padding: const EdgeInsets.all(2.0),
      decoration: BoxDecoration(color: colorScheme.surfaceVariant.withOpacity(0.7), borderRadius: BorderRadius.circular(12.0)),
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      height: 50,
      child: LayoutBuilder(builder: (context, constraints) {
        final double tabWidth = (constraints.maxWidth - 4.0) / 2;
        return Stack(children: [
          AnimatedPositioned(duration: const Duration(milliseconds: 250), curve: Curves.easeInOut, left: tabWidth * _tabController.index, top: 0, bottom: 0, child: Container(width: tabWidth, decoration: BoxDecoration(color: colorScheme.primary, borderRadius: BorderRadius.circular(12.0)))),
          Row(children: [
            _buildAnimatedTabItem(context, "$followerCount Người theo dõi", 0),
            _buildAnimatedTabItem(context, "$followingCount Đang theo dõi", 1),
          ])
        ]);
      }),
    );
  }

  Widget _buildAnimatedTabItem(BuildContext context, String text, int index) {
    return Expanded(child: GestureDetector(onTap: () => _tabController.animateTo(index), child: Container(color: Colors.transparent, alignment: Alignment.center, child: Text(text, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.0, color: _tabController.index == index ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurfaceVariant)))));
  }

  Widget _buildUserList(List<Map<String, dynamic>> users, FollowOtherUserController controller, String listType) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    if (users.isEmpty) {
      return Center(child: Text(listType == 'Followers' ? "Chưa có người theo dõi nào." : "Chưa theo dõi ai."));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        final String targetUserId = user['uid'] as String;

        if (targetUserId == controller.currentUserId) {
          return const SizedBox.shrink();
        }

        final bool amIFollowing = controller.myFollowingIds.contains(targetUserId);
        final bool isPending = controller.myPendingRequests.contains(targetUserId);
        final String targetAccountType = user['accountType'] ?? 'public';
        final bool isMutual = listType == 'Followers' && controller.myFollowingIds.contains(targetUserId);

        String subtitle;
        if (isMutual) {
          subtitle = 'Bạn cũng theo dõi người này';
        } else {
          subtitle = listType == 'Followers' ? 'Theo dõi người dùng này' : 'Đang được người dùng này theo dõi';
        }

        return _UserFollowTile(
          key: ValueKey(targetUserId),
          itemBackgroundColor: itemBackgroundColor,
          targetUserId: targetUserId,
          name: user['username'] ?? 'Người dùng vô danh',
          avatarUrl: user['avatarUrl'] ?? '',
          subtitle: subtitle,
          amIFollowing: amIFollowing,
          isPending: isPending,
          targetAccountType: targetAccountType,
          controller: controller,
        );
      },
    );
  }
}

class _UserFollowTile extends StatelessWidget {
  final Color itemBackgroundColor;
  final String targetUserId;
  final String name;
  final String avatarUrl;
  final String subtitle;
  final bool amIFollowing;
  final bool isPending;
  final String targetAccountType;
  final FollowOtherUserController controller;

  const _UserFollowTile({
    Key? key,
    required this.itemBackgroundColor,
    required this.targetUserId,
    required this.name,
    required this.avatarUrl,
    required this.subtitle,
    required this.amIFollowing,
    required this.isPending,
    required this.targetAccountType,
    required this.controller,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    String buttonText = 'Theo dõi';
    final bool isInactive = amIFollowing || isPending;
    if (amIFollowing) {
      buttonText = 'Đang theo dõi';
    } else if (isPending) {
      buttonText = 'Đã yêu cầu';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
        leading: GestureDetector(
          onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => FollowProfilePage(targetUserId: targetUserId))),
          child: CircleAvatar(
            radius: 24,
            backgroundImage: avatarUrl.isNotEmpty ? CachedNetworkImageProvider(avatarUrl) : null,
            child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 28) : null,
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade600)),
        trailing: SizedBox(
          width: 110,
          height: 36,
          child: TextButton(
            onPressed: () => controller.toggleFollow(targetUserId, targetAccountType, amIFollowing),
            style: TextButton.styleFrom(
              backgroundColor: isInactive ? colorScheme.surfaceVariant : colorScheme.primary,
              foregroundColor: isInactive ? colorScheme.onSurfaceVariant : colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
            ),
            child: Text(buttonText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ),
        onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => FollowProfilePage(targetUserId: targetUserId))),
      ),
    );
  }
}
