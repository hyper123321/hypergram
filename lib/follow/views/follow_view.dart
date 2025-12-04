// follow/views/follow_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';

import '../controllers/follow_controller.dart';
import 'follow_profile_view.dart';
import '../../search/views/search_view.dart';

class FollowPage extends StatefulWidget {
  final int initialIndex;
  const FollowPage({Key? key, this.initialIndex = 0}) : super(key: key);

  @override
  State<FollowPage> createState() => _FollowPageState();
}

class _FollowPageState extends State<FollowPage> with TickerProviderStateMixin {
  late FollowController _controller;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _controller = FollowController();

    final bool isGuest = _controller.currentUserId == null;
    final int tabLength = isGuest ? 1 : 3;
    final int initialIndex = isGuest ? 0 : widget.initialIndex;

    _tabController = TabController(
        length: tabLength, vsync: this, initialIndex: initialIndex);

    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>?>(
      stream: _controller.getOutgoingRequestsStream(),
      builder: (context, outgoingRequestSnapshot) {
        final myPendingRequestsToOthers = (outgoingRequestSnapshot.data?.docs ?? [])
            .map((r) => r['receiverId'] as String)
            .toSet();

        // CHECK: Guest
        if (_controller.getCurrentUserStream() == null) {
          return _buildScaffold(context, localizations, colorScheme, itemBackgroundColor, myPendingRequestsToOthers, isGuest: true);
        }

        // CHECK: User đã đăng nhập
        return StreamBuilder<DocumentSnapshot>(
          stream: _controller.getCurrentUserStream()!,
          builder: (context, currentUserSnapshot) {
            if (!currentUserSnapshot.hasData || !currentUserSnapshot.data!.exists) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            final userData = currentUserSnapshot.data?.data() as Map<String, dynamic>? ?? {};
            final myFollowingIds = (userData['friends'] as List? ?? []).map((e) => e.toString()).toList();
            final myFollowerIds = (userData['followers'] as List? ?? []).map((e) => e.toString()).toList();
            final followerCount = myFollowerIds.length;
            final followingCount = myFollowingIds.length;
            final String myAccountType = userData['accountType'] ?? 'public';

            return _buildScaffold(
                context, localizations, colorScheme, itemBackgroundColor, myPendingRequestsToOthers,
                isGuest: false,
                followerCount: followerCount,
                followingCount: followingCount,
                myAccountType: myAccountType,
                myFollowingIds: myFollowingIds,
                myFollowerIds: myFollowerIds
            );
          },
        );
      },
    );
  }

  // Scaffold chung cho cả Guest và User
  Widget _buildScaffold(
      BuildContext context,
      AppLocalizations localizations,
      ColorScheme colorScheme,
      Color itemBackgroundColor,
      Set<String> myPendingRequestsToOthers,
      {
        bool isGuest = false,
        int followerCount = 0,
        int followingCount = 0,
        String myAccountType = 'public',
        List<String> myFollowingIds = const [],
        List<String> myFollowerIds = const [],
      }
      ) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(localizations.translate('follow'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        // --- NÚT TÌM KIẾM ---
        actions: [
          IconButton(
            icon: const Icon(Icons.search, size: 28.0),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchPage()));
            },
            tooltip: localizations.translate('search'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isGuest)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(vertical: 12),
              width: double.infinity,
              decoration: BoxDecoration(color: colorScheme.surfaceVariant.withOpacity(0.7), borderRadius: BorderRadius.circular(12.0)),
              child: Center(child: Text("Tất cả người dùng", style: TextStyle(fontWeight: FontWeight.w600, color: colorScheme.onSurfaceVariant))),
            )
          else
            _buildTabBar(context, colorScheme, followerCount, followingCount, localizations),

          if (!isGuest && myAccountType == 'private')
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _controller.getIncomingRequestsStream(),
              builder: (context, requestSnapshot) {
                if (requestSnapshot.hasData && requestSnapshot.data!.docs.isNotEmpty) {
                  return _buildPendingRequestsList(context, requestSnapshot.data!.docs, itemBackgroundColor, colorScheme);
                }
                return const SizedBox.shrink();
              },
            ),

          Expanded(
            child: isGuest
                ? _buildAllUsersTab(context, itemBackgroundColor: itemBackgroundColor, myFollowingIds: [], myPendingRequestsToOthers: myPendingRequestsToOthers)
                : TabBarView(
              controller: _tabController,
              children: [
                _buildFollowList(context, listType: 'follower', itemBackgroundColor: itemBackgroundColor, myFollowingIds: myFollowingIds, listIdsToQuery: myFollowerIds, myPendingRequestsToOthers: myPendingRequestsToOthers),
                _buildFollowList(context, listType: 'following', itemBackgroundColor: itemBackgroundColor, myFollowingIds: myFollowingIds, listIdsToQuery: myFollowingIds, myPendingRequestsToOthers: myPendingRequestsToOthers),
                _buildAllUsersTab(context, itemBackgroundColor: itemBackgroundColor, myFollowingIds: myFollowingIds, myPendingRequestsToOthers: myPendingRequestsToOthers),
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
        final double tabWidth = (constraints.maxWidth - 4.0) / 3;
        return Stack(children: [
          AnimatedPositioned(duration: const Duration(milliseconds: 250), curve: Curves.easeInOut, left: tabWidth * _tabController.index, top: 0, bottom: 0, child: Container(width: tabWidth, decoration: BoxDecoration(color: colorScheme.primary, borderRadius: BorderRadius.circular(12.0)))),
          Row(children: [
            _buildAnimatedTabItem(context, localizations.translate('followersCount', {'count': followerCount.toString()}), 0),
            _buildAnimatedTabItem(context, localizations.translate('followingCount', {'count': followingCount.toString()}), 1),
            _buildAnimatedTabItem(context, "Tất cả", 2)
          ])
        ]);
      }),
    );
  }

  Widget _buildAnimatedTabItem(BuildContext context, String text, int index) {
    return Expanded(child: GestureDetector(onTap: () => _tabController.animateTo(index), child: Container(color: Colors.transparent, alignment: Alignment.center, child: Text(text, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.0, color: _tabController.index == index ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurfaceVariant)))));
  }

  // LIST: FOLLOWER & FOLLOWING
  Widget _buildFollowList(BuildContext context, {required String listType, required Color itemBackgroundColor, required List<String> myFollowingIds, required List<String> listIdsToQuery, required Set<String> myPendingRequestsToOthers}) {
    final localizations = AppLocalizations.of(context);
    if (listIdsToQuery.isEmpty) {
      return Center(child: Text(listType == 'follower' ? "Bạn chưa có người theo dõi nào." : "Bạn chưa theo dõi ai."));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _controller.getUsersByIdsStream(listIdsToQuery),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text("Danh sách trống."));
          final docs = snapshot.data!.docs;
          final filteredDocs = docs.where((doc) => doc.id != _controller.currentUserId).toList();

          return ListView.builder(
            itemCount: filteredDocs.length,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            itemBuilder: (context, index) {
              final userData = filteredDocs[index].data();
              final String targetUserId = filteredDocs[index].id;
              return _UserFollowTile(
                key: ValueKey(targetUserId), itemBackgroundColor: itemBackgroundColor, targetUserId: targetUserId, name: userData['username'] ?? localizations.translate('anonymousUser'),
                subtitle: listType == 'follower' ? localizations.translate('isFollowingYou') : localizations.translate('youAreFollowing'),
                initialAmIFollowing: myFollowingIds.contains(targetUserId), initialIsPrivate: userData['accountType'] == 'private', initialIsPending: myPendingRequestsToOthers.contains(targetUserId), targetAccountType: userData['accountType'] ?? 'public', listType: listType, controller: _controller,
              );
            },
          );
        });
  }

  // --- TAB 3: TẤT CẢ NGƯỜI DÙNG ---
  Widget _buildAllUsersTab(BuildContext context, {required Color itemBackgroundColor, required List<String> myFollowingIds, required Set<String> myPendingRequestsToOthers}) {
    final localizations = AppLocalizations.of(context);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _controller.getAllUsersStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData) return const Center(child: Text("Không có người dùng nào."));
          var allDocs = snapshot.data!.docs;

          var filteredDocs = allDocs.where((doc) {
            if (_controller.currentUserId == null) return true;
            return doc.id != _controller.currentUserId && !myFollowingIds.contains(doc.id);
          }).toList();

          if (filteredDocs.isEmpty) return const Center(child: Text("Không có gợi ý mới."));

          Map<String, List<String>> mutualConnections = {};
          if (_controller.currentUserId != null && myFollowingIds.isNotEmpty) {
            final myFriendsDocs = allDocs.where((doc) => myFollowingIds.contains(doc.id));
            for (var friendDoc in myFriendsDocs) {
              final friendData = friendDoc.data();
              final String friendName = friendData['username'] ?? 'User';
              final List<dynamic> friendsOfFriend = friendData['friends'] ?? [];
              for (var potentialFriendId in friendsOfFriend) {
                if (potentialFriendId != _controller.currentUserId && !myFollowingIds.contains(potentialFriendId)) {
                  if (!mutualConnections.containsKey(potentialFriendId)) {
                    mutualConnections[potentialFriendId] = [];
                  }
                  mutualConnections[potentialFriendId]!.add(friendName);
                }
              }
            }
            filteredDocs.sort((a, b) {
              int countA = mutualConnections[a.id]?.length ?? 0;
              int countB = mutualConnections[b.id]?.length ?? 0;
              return countB.compareTo(countA);
            });
          }

          return ListView.builder(
            itemCount: filteredDocs.length,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            itemBuilder: (context, index) {
              final doc = filteredDocs[index];
              final userData = doc.data();
              final String targetUserId = doc.id;
              final bool isPrivate = userData['accountType'] == 'private';

              String subtitle = "";
              if (_controller.currentUserId != null) {
                List<String>? mutuals = mutualConnections[targetUserId];
                if (mutuals != null && mutuals.isNotEmpty) {
                  String names = mutuals.take(2).join(', ');
                  if (mutuals.length > 2) names += ", ...";
                  subtitle = "$names đã follow người này";
                }
              }

              return _UserFollowTile(
                key: ValueKey(targetUserId), itemBackgroundColor: itemBackgroundColor, targetUserId: targetUserId, name: userData['username'] ?? localizations.translate('anonymousUser'),
                subtitle: subtitle,
                initialAmIFollowing: false, initialIsPrivate: isPrivate, initialIsPending: isPrivate && myPendingRequestsToOthers.contains(targetUserId), targetAccountType: userData['accountType'] ?? 'public', listType: 'suggestion', controller: _controller,
              );
            },
          );
        });
  }

  Widget _buildPendingRequestsList(BuildContext context, List<QueryDocumentSnapshot> requests, Color itemBackgroundColor, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0), border: Border.all(color: colorScheme.error.withOpacity(0.3))),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Yêu cầu Theo dõi (${requests.length})', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.error)), Icon(Icons.person_add_alt_1_outlined, color: colorScheme.error)]),
        const Divider(),
        ...requests.map((doc) {
          final senderId = doc['senderId']; final requestId = doc.id;
          return FutureBuilder<DocumentSnapshot>(future: FirebaseFirestore.instance.collection('users').doc(senderId).get(), builder: (context, userSnapshot) {
            String senderName = '...';
            if (userSnapshot.hasData) { senderName = (userSnapshot.data!.data() as Map<String, dynamic>)['username'] ?? 'Ẩn danh'; }
            return ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Text(senderName.isNotEmpty ? senderName[0] : '?')), title: Text(senderName), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton(onPressed: () => _controller.handleRequest(context, requestId, senderId, true), child: const Text('Xác nhận', style: TextStyle(fontWeight: FontWeight.bold)), style: TextButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)))),
              TextButton(onPressed: () => _controller.handleRequest(context, requestId, senderId, false), child: const Text('Hủy', style: TextStyle(color: Colors.grey)), style: TextButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)))),
            ]));
          });
        }).toList()
      ]),
    );
  }
}

class _UserFollowTile extends StatefulWidget {
  final Color itemBackgroundColor; final String targetUserId; final String name; final String? subtitle;
  final bool initialAmIFollowing; final bool initialIsPrivate; final bool initialIsPending;
  final String targetAccountType; final String listType; final FollowController controller;

  const _UserFollowTile({Key? key, required this.itemBackgroundColor, required this.targetUserId, required this.name, required this.subtitle, required this.initialAmIFollowing, required this.initialIsPrivate, required this.initialIsPending, required this.targetAccountType, required this.listType, required this.controller}) : super(key: key);

  @override
  State<_UserFollowTile> createState() => _UserFollowTileState();
}

class _UserFollowTileState extends State<_UserFollowTile> {
  late bool amIFollowing; late bool isPending;

  @override
  void initState() { super.initState(); amIFollowing = widget.initialAmIFollowing; isPending = widget.initialIsPending; }

  @override
  void didUpdateWidget(covariant _UserFollowTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialAmIFollowing != widget.initialAmIFollowing) amIFollowing = widget.initialAmIFollowing;
    if (oldWidget.initialIsPending != widget.initialIsPending) isPending = widget.initialIsPending;
  }

  void _handlePress() {
    if (widget.controller.currentUserId == null) { widget.controller.showLoginRequiredSheet(context); return; }
    setState(() {
      if (amIFollowing) { amIFollowing = false; } else if (widget.initialIsPrivate) { isPending = !isPending; } else { amIFollowing = true; }
    });
    widget.controller.toggleFollow(context, widget.targetUserId, widget.targetAccountType, widget.initialAmIFollowing);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    String buttonText = localizations.translate('follow');
    final isInactive = amIFollowing || (widget.initialIsPrivate && isPending);

    if (amIFollowing) {
      buttonText = localizations.translate('unfollow');
    } else if (widget.initialIsPrivate && isPending) {
      buttonText = 'Đã gửi yêu cầu';
    }

    return InkWell(
      onTap: () {
        Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => FollowProfilePage(targetUserId: widget.targetUserId))
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        decoration: BoxDecoration(color: widget.itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          leading: CircleAvatar(child: Text(widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?')),
          title: Row(children: [Flexible(child: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold))), if (widget.initialIsPrivate) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.lock_outline, size: 14, color: Colors.grey))]),
          subtitle: (widget.subtitle != null && widget.subtitle!.isNotEmpty) ? Text(widget.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade600)) : null,
          trailing: SizedBox(
            width: 110,
            height: 36,
            child: TextButton(
              onPressed: _handlePress,
              style: TextButton.styleFrom(
                  backgroundColor: isInactive ? colorScheme.surfaceVariant : colorScheme.primary,
                  foregroundColor: isInactive ? colorScheme.onSurfaceVariant : colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0))
              ),
              child: Text(buttonText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ),
        ),
      ),
    );
  }
}
