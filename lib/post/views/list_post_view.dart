// list_post_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


// --- SỬA IMPORT ---
import '/post/controllers/post_functions_controller.dart'; // Đổi từ postfunction.dart
// -----------------

import '/post/views/detail_post_view.dart';
import '/post/views/media_view_page.dart';
import '/post/views/comment_input_view.dart';
import '/post/views/comment_tile_view.dart';

import 'package:hypergram/services/localization/applocalizations.dart';
import 'package:hypergram/services/localization/stringextensions.dart';
import 'package:hypergram/services/utils/toastutil.dart';

import '/post/controllers/post_controller.dart';
import '/post/models/post_model.dart';

// ==================================================================
// 1. WIDGET: POST LIST (DANH SÁCH BÀI ĐĂNG)
// ==================================================================
class PostList extends StatefulWidget {
  const PostList({Key? key}) : super(key: key);

  @override
  State<PostList> createState() => _PostListState();
}

class _PostListState extends State<PostList> {
  late PostController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PostController();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        final currentUserId = authSnapshot.data?.uid;

        if (currentUserId != null) {
          // Lấy danh sách bạn bè để lọc Privacy
          return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
              builder: (context, userSnapshot) {
                List<String> myFollowingIds = [];
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  myFollowingIds = List<String>.from((userSnapshot.data!.data() as Map<String, dynamic>?)?['friends'] ?? []);
                }
                return _buildPostQuery(context, myFollowingIds);
              }
          );
        }
        // Guest Mode
        return _buildPostQuery(context, []);
      },
    );
  }

  Widget _buildPostQuery(BuildContext context, List<String> myFollowingIds) {
    // Query gốc: Lấy tất cả các loại có thể xem (Public, Follower, Private)
    // Logic lọc chi tiết sẽ nằm ở Controller
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('posts')
        .where('privacy', whereIn: ['public', 'followers', 'private'])
        .orderBy('createdAt', descending: true);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Center(child: Text('errorLoadPosts'.tr(context)));
        }

        final allDocs = snapshot.data?.docs ?? [];

        // GỌI CONTROLLER ĐỂ LỌC BÀI VIẾT
        final filteredDocs = _controller.filterPosts(allDocs, myFollowingIds);

        if (filteredDocs.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                Center(child: Text('noPostsYet'.tr(context))),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            itemCount: filteredDocs.length,
            itemBuilder: (context, index) {
              return PostItem(
                  postSnapshot: filteredDocs[index],
                  controller: _controller // Truyền controller xuống
              );
            },
          ),
        );
      },
    );
  }
}


// ==================================================================
// 2. WIDGET: POST ITEM (MỘT BÀI ĐĂNG)
// ==================================================================
class PostItem extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;
  final PostController? controller; // Controller được truyền vào (optional)

  const PostItem({
    Key? key,
    required this.postSnapshot,
    this.controller,
  }) : super(key: key);

  @override
  State<PostItem> createState() => _PostItemState();
}

class _PostItemState extends State<PostItem> {
  late PostController _controller;
  late PageController _pageController;

  // Local state cho UI mượt
  late PostModel _post;
  int _likeCount = 0;
  bool _isLiked = false;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? PostController(); // Sử dụng controller có sẵn hoặc tạo mới
    _controller.fetchCurrentUsername();
    _pageController = PageController();

    _updateLocalStateFromSnapshot();
  }

  void _updateLocalStateFromSnapshot() {
    _post = PostModel.fromSnapshot(widget.postSnapshot);
    _likeCount = _post.likes.length;
    // Kiểm tra like
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    _isLiked = currentUid != null && _post.likes.contains(currentUid);
  }

  @override
  void didUpdateWidget(covariant PostItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.postSnapshot != oldWidget.postSnapshot) {
      setState(() {
        _updateLocalStateFromSnapshot();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Hàm xử lý Like (Optimistic UI)
  Future<void> _handleLike() async {
    final previousLiked = _isLiked;
    final previousCount = _likeCount;

    // 1. Cập nhật UI ngay lập tức
    setState(() {
      if (_isLiked) {
        _likeCount--;
        _isLiked = false;
      } else {
        _likeCount++;
        _isLiked = true;
      }
    });

    // 2. Gọi Controller xử lý DB
    try {
      await _controller.toggleLike(context, _post, previousLiked);
    } catch (e) {
      // Revert nếu lỗi
      if (mounted) {
        setState(() {
          _likeCount = previousCount;
          _isLiked = previousLiked;
        });
      }
    }
  }

  // Hàm hiển thị Option Sheet
  void _showPostOptionsSheet() {
    final currentUser = FirebaseAuth.instance.currentUser;
    final bool isOwner = (currentUser?.uid == _post.userId);
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(sheetContext).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16.0)),
          ),
          padding: EdgeInsets.only(
              top: 16.0, left: 16.0, right: 16.0,
              bottom: 16.0 + MediaQuery.of(sheetContext).padding.bottom
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2.0))),
              const SizedBox(height: 16),

              if (isOwner) ...[
                // SỬA: PostFunctionsController.editPost
                _buildOptionItem(icon: Icons.edit_outlined, text: "Chỉnh sửa bài viết",
                    onTap: () => PostFunctionsController.editPost(context), bgColor: itemBackgroundColor, colorScheme: colorScheme),
                // SỬA: PostFunctionsController.changeStatus
                _buildOptionItem(icon: Icons.privacy_tip_outlined, text: "Thay đổi trạng thái",
                    onTap: () => PostFunctionsController.changeStatus(context), bgColor: itemBackgroundColor, colorScheme: colorScheme),
              ],

              if (currentUser != null)
              // SỬA: PostFunctionsController.savePost
                _buildOptionItem(icon: Icons.bookmark_border_outlined, text: "Lưu bài viết",
                    onTap: () => PostFunctionsController.savePost(context, _post.id), bgColor: itemBackgroundColor, colorScheme: colorScheme),

              if (_post.content.isNotEmpty)
              // SỬA: PostFunctionsController.copyText
                _buildOptionItem(icon: Icons.copy_outlined, text: "Sao chép văn bản",
                    onTap: () => PostFunctionsController.copyText(context, _post.content), bgColor: itemBackgroundColor, colorScheme: colorScheme),

              if (_post.imageUrls.isNotEmpty)
              // SỬA: PostFunctionsController.downloadImage
                _buildOptionItem(icon: Icons.download_outlined, text: "Tải xuống hình ảnh",
                    onTap: () => PostFunctionsController.downloadImage(context, _post.imageUrls), bgColor: itemBackgroundColor, colorScheme: colorScheme),

              if (isOwner)
                _buildOptionItem(icon: Icons.delete_outline, text: "Xóa bài viết",
                    // SỬA: PostFunctionsController.handleDelete
                    onTap: () => PostFunctionsController.handleDelete(context, _post.id),
                    bgColor: itemBackgroundColor, colorScheme: colorScheme, textColor: Colors.redAccent, iconColor: Colors.redAccent),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionItem({required IconData icon, required String text, required VoidCallback onTap, required Color bgColor, required ColorScheme colorScheme, Color? textColor, Color? iconColor}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        leading: Icon(icon, color: iconColor ?? colorScheme.onSurfaceVariant),
        title: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: textColor ?? colorScheme.onSurface)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
        onTap: onTap,
      ),
    );
  }

  void _showCommentWindow({String? replyToUsername}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentInputSheet(
        postId: _post.id,
        postOwnerId: _post.userId,
        initialReplyToUsername: replyToUsername,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final Color defaultActionColor = Colors.grey.shade600;

    return InkWell(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => DetailPostPage(postSnapshot: widget.postSnapshot)));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Avatar, Name, Privacy, Option
            Row(
              children: [
                // User Avatar
                StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').doc(_post.userId).snapshots(),
                    builder: (context, userSnapshot) {
                      String avatarUrl = '';
                      String displayChar = _post.username.isNotEmpty ? _post.username[0].toUpperCase() : '?';
                      if (userSnapshot.hasData && userSnapshot.data!.exists) {
                        avatarUrl = (userSnapshot.data!.data() as Map<String, dynamic>)['avatarUrl'] ?? '';
                      }
                      return CircleAvatar(
                        radius: 20,
                        backgroundColor: colorScheme.primaryContainer,
                        backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                        child: avatarUrl.isEmpty ? Text(displayChar, style: TextStyle(color: colorScheme.onPrimaryContainer)) : null,
                      );
                    }
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_post.username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Row(
                        children: [
                          Text(_post.getTimeAgo(), style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                          _buildPrivacyIndicator(_post.privacy),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_horiz),
                  onPressed: _showPostOptionsSheet,
                ),
              ],
            ),

            const SizedBox(height: 12),
            // Content Text
            if (_post.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(_post.content, style: const TextStyle(fontSize: 15)),
              ),

            // Images
            if (_post.imageUrls.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                child: Container(
                  height: 250,
                  color: Colors.grey.shade200,
                  child: Stack(
                    alignment: Alignment.topRight,
                    children: [
                      PageView.builder(
                        controller: _pageController,
                        itemCount: _post.imageUrls.length,
                        itemBuilder: (context, index) {
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(
                                  builder: (context) => MediaViewPage(
                                    imageUrls: _post.imageUrls,
                                    initialIndex: index,
                                  )
                              ));
                            },
                            child: Image.network(
                              _post.imageUrls[index],
                              height: 250,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator()),
                              errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image)),
                            ),
                          );
                        },
                        onPageChanged: (int page) {
                          setState(() { _currentPage = page; });
                        },
                      ),
                      if (_post.imageUrls.length > 1)
                        Positioned(
                          top: 8.0, right: 8.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                            decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(20.0)),
                            child: Text("${_currentPage + 1}/${_post.imageUrls.length}", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 12),

            // Like Count
            if (_likeCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    Icon(Icons.thumb_up, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text('$_likeCount', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  ],
                ),
              ),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _handleLike,
                      icon: Icon(_isLiked ? Icons.thumb_up : Icons.thumb_up_outlined, size: 20, color: _isLiked ? colorScheme.primary : defaultActionColor),
                      label: Text('like'.tr(context), style: TextStyle(color: _isLiked ? colorScheme.primary : defaultActionColor), overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: () => _showCommentWindow(),
                      icon: Icon(Icons.comment_outlined, size: 20, color: defaultActionColor),
                      label: Text('comment'.tr(context), style: TextStyle(color: defaultActionColor), overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: (){ /* Share Logic */ },
                      icon: Icon(Icons.share_outlined, size: 20, color: defaultActionColor),
                      label: Text('share'.tr(context), style: TextStyle(color: defaultActionColor), overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ],
            ),

            // Comment Preview
            _CommentPreviewSection(
              postId: _post.id,
              commentCount: _post.commentCount,
              itemBackgroundColor: itemBackgroundColor,
              onReply: (username) => _showCommentWindow(replyToUsername: username),
              onViewAll: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => DetailPostPage(postSnapshot: widget.postSnapshot)));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacyIndicator(String privacy) {
    IconData icon;
    Color color;
    final Color defaultColor = Theme.of(context).colorScheme.onSurfaceVariant;
    switch (privacy) {
      case 'followers': icon = Icons.group_outlined; color = Colors.green; break;
      case 'private': icon = Icons.lock_outline; color = Colors.redAccent; break;
      case 'public': default: icon = Icons.public_outlined; color = Colors.blue; break;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Text('•', style: TextStyle(fontSize: 12, color: defaultColor, fontWeight: FontWeight.bold)),
        ),
        Icon(icon, size: 14, color: color),
      ],
    );
  }
}


// ==================================================================
// 3. WIDGET: COMMENT PREVIEW (GIỮ NGUYÊN NHƯ CŨ NHƯNG GỌN HƠN)
// ==================================================================
class _CommentPreviewSection extends StatelessWidget {
  final String postId;
  final int commentCount;
  final Color itemBackgroundColor;
  final Function() onViewAll;
  final Function(String) onReply;

  const _CommentPreviewSection({
    Key? key,
    required this.postId,
    required this.commentCount,
    required this.itemBackgroundColor,
    required this.onViewAll,
    required this.onReply,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (commentCount == 0) return const SizedBox.shrink();

    final query = FirebaseFirestore.instance
        .collection('comments')
        .where('postId', isEqualTo: postId)
        .orderBy('createdAt', descending: true)
        .limit(20);

    return Container(
      margin: const EdgeInsets.only(top: 12.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: itemBackgroundColor,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onViewAll,
            child: Text("Bình luận ($commentCount)", style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
          ),
          const SizedBox(height: 8.0),
          StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 30, child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();

              final docs = snapshot.data!.docs;
              // Tìm comment nhiều like nhất
              docs.sort((a, b) {
                int likesA = (a.data() as Map<String, dynamic>)['likes']?.length ?? 0;
                int likesB = (b.data() as Map<String, dynamic>)['likes']?.length ?? 0;
                return likesB.compareTo(likesA);
              });

              final featuredComment = docs.first as DocumentSnapshot<Map<String, dynamic>>;
              return CommentTile(commentDoc: featuredComment, onReply: onReply);
            },
          ),
        ],
      ),
    );
  }
}