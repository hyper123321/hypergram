// detail_post_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/post/views/media_view_page.dart';
import '/post/views/comment_tile_view.dart';
import '/services/localization/applocalizations.dart';
import '/services/localization/stringextensions.dart';

import '/post/controllers/detail_post_controller.dart';
import '/post/models/detail_post_model.dart';

class DetailPostPage extends StatelessWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;

  const DetailPostPage({Key? key, required this.postSnapshot}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DetailPostController(),
      child: _DetailPostView(postSnapshot: postSnapshot),
    );
  }
}

class _DetailPostView extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;
  const _DetailPostView({Key? key, required this.postSnapshot}) : super(key: key);

  @override
  State<_DetailPostView> createState() => _DetailPostViewState();
}

class _DetailPostViewState extends State<_DetailPostView> {

  @override
  void initState() {
    super.initState();
    // Khởi tạo controller với snapshot truyền vào
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DetailPostController>().init(widget.postSnapshot);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe controller
    final controller = context.watch<DetailPostController>();
    final controllerRead = context.read<DetailPostController>();

    // Nếu chưa init xong (post chưa có data), hiển thị loading hoặc rỗng
    // Ở đây dùng try-catch thông qua getter 'post' để tránh lỗi LateInitializationError
    DetailPostModel? post;
    try {
      post = controller.post;
    } catch (e) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Bài đăng", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            onPressed: () => controllerRead.showPostOptions(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async { await Future.delayed(const Duration(seconds: 1)); setState(() {}); },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                children: [
                  // WIDGET CHI TIẾT BÀI ĐĂNG
                  _PostContentItem(post: post, controller: controllerRead),

                  const SizedBox(height: 24),
                  Text('comments'.tr(context), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 16),

                  // DANH SÁCH BÌNH LUẬN
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: controllerRead.getCommentsStream(),
                    builder: (context, commentSnapshot) {
                      if (commentSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                      }
                      if (commentSnapshot.hasError) {
                        return Center(child: Text('errorLoadComments'.tr(context)));
                      }
                      if (!commentSnapshot.hasData || commentSnapshot.data!.docs.isEmpty) {
                        return Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text('noCommentsYet'.tr(context))));
                      }

                      final commentDocs = commentSnapshot.data!.docs;

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: commentDocs.length,
                        itemBuilder: (context, index) {
                          final isLightMode = Theme.of(context).brightness == Brightness.light;
                          final Color itemBackgroundColor = isLightMode
                              ? Colors.white.withOpacity(0.95)
                              : Colors.white.withOpacity(0.05);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8.0),
                            padding: const EdgeInsets.all(12.0),
                            decoration: BoxDecoration(
                              color: itemBackgroundColor,
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            child: CommentTile(
                              commentDoc: commentDocs[index],
                              onReply: (username) => controllerRead.openCommentPopup(context, replyToUsername: username),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // BOTTOM INPUT BAR
          InkWell(
            onTap: () => controllerRead.openCommentPopup(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: Colors.grey.shade300, width: 0.5)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20.0),
                        ),
                        child: Text(
                          'writeCommentHint'.tr(context),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.send_rounded, color: Theme.of(context).colorScheme.primary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGET CON: HIỂN THỊ NỘI DUNG BÀI VIẾT ---
class _PostContentItem extends StatefulWidget {
  final DetailPostModel post;
  final DetailPostController controller;

  const _PostContentItem({Key? key, required this.post, required this.controller}) : super(key: key);

  @override
  State<_PostContentItem> createState() => _PostContentItemState();
}

class _PostContentItemState extends State<_PostContentItem> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildPrivacyIndicator(String privacy, BuildContext context) {
    IconData icon;
    String textKey;
    Color color;
    final Color defaultColor = Theme.of(context).colorScheme.onSurfaceVariant;

    switch (privacy) {
      case 'followers': icon = Icons.group_outlined; textKey = 'followers'; color = Colors.green; break;
      case 'private': icon = Icons.lock_outline; textKey = 'private'; color = Colors.redAccent; break;
      case 'public': default: icon = Icons.public_outlined; textKey = 'public'; color = Colors.blue; break;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Text('•', style: TextStyle(fontSize: 12, color: defaultColor, fontWeight: FontWeight.bold)),
        ),
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(textKey.tr(context), style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final Color defaultActionColor = Colors.grey.shade600;
    final post = widget.post;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').doc(post.userId).snapshots(),
                  builder: (context, userSnapshot) {
                    String avatarUrl = '';
                    String displayChar = post.username.isNotEmpty ? post.username[0].toUpperCase() : '?';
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
                    Text(post.username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Row(
                      children: [
                        Text(post.getTimeAgo(), style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                        _buildPrivacyIndicator(post.privacy, context),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (post.content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(post.content, style: const TextStyle(fontSize: 15)),
            ),

          if (post.imageUrls.isNotEmpty)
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
                      itemCount: post.imageUrls.length,
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(
                                builder: (context) => MediaViewPage(imageUrls: post.imageUrls, initialIndex: index)
                            ));
                          },
                          child: Image.network(
                            post.imageUrls[index],
                            height: 250, width: double.infinity, fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator()),
                            errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image)),
                          ),
                        );
                      },
                      onPageChanged: (int page) => setState(() { _currentPage = page; }),
                    ),
                    if (post.imageUrls.length > 1)
                      Positioned(
                        top: 8.0, right: 8.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(20.0)),
                          child: Text("${_currentPage + 1}/${post.imageUrls.length}", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),
          if (post.likeCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Icon(Icons.thumb_up, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text('${post.likeCount}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(flex: 5, child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                onPressed: () => widget.controller.toggleLike(context),
                icon: Icon(post.isLiked ? Icons.thumb_up : Icons.thumb_up_outlined, size: 20, color: post.isLiked ? colorScheme.primary : defaultActionColor),
                label: Text('like'.tr(context), style: TextStyle(color: post.isLiked ? colorScheme.primary : defaultActionColor), overflow: TextOverflow.ellipsis),
              ))),
              Expanded(flex: 6, child: Align(alignment: Alignment.center, child: TextButton.icon(
                onPressed: () => widget.controller.openCommentPopup(context),
                icon: Icon(Icons.comment_outlined, size: 20, color: defaultActionColor),
                label: Text('comment'.tr(context), style: TextStyle(color: defaultActionColor), overflow: TextOverflow.ellipsis),
              ))),
              Expanded(flex: 5, child: Align(alignment: Alignment.centerRight, child: TextButton.icon(
                onPressed: null,
                icon: Icon(Icons.share_outlined, size: 20, color: defaultActionColor),
                label: Text('share'.tr(context), style: TextStyle(color: defaultActionColor), overflow: TextOverflow.ellipsis),
              ))),
            ],
          ),
        ],
      ),
    );
  }
}
