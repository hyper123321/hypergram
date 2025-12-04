// post/views/list_post_view.dart
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/post/views/detail_post_view.dart';
import '/post/views/media_view_page.dart';
import '/post/views/comment_input_view.dart';
import '/post/views/comment_tile_view.dart';

import 'package:hypergram/services/localization/applocalizations.dart';
import 'package:hypergram/services/localization/stringextensions.dart';
import 'package:hypergram/services/utils/toastutil.dart';

import '../controllers/post_controller.dart';
import '../controllers/post_functions_controller.dart';
import '../models/post_model.dart';

class PostList extends StatelessWidget {
  const PostList({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PostController(),
      child: const _PostListView(),
    );
  }
}

class _PostListView extends StatefulWidget {
  const _PostListView({Key? key}) : super(key: key);

  @override
  State<_PostListView> createState() => _PostListViewState();
}

class _PostListViewState extends State<_PostListView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PostController>().initPosts();
    });

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      context.read<PostController>().loadMorePosts();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PostController>();

    if (controller.isLoading && controller.posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.posts.isEmpty && !controller.isLoading) {
      return RefreshIndicator(
        onRefresh: () => controller.refreshPosts(),
        child: ListView(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.3),
            Center(child: Text('noPostsYet'.tr(context))),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.refreshPosts(),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        itemCount: controller.posts.length + 1,
        itemBuilder: (context, index) {
          if (index == controller.posts.length) {
            if (controller.isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (!controller.hasMore && controller.posts.isNotEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: Text("Đã hiển thị hết bài viết", style: TextStyle(color: Colors.grey))),
              );
            }
            return const SizedBox.shrink();
          }

          return PostItem(
            postSnapshot: controller.posts[index],
            controller: controller,
          );
        },
      ),
    );
  }
}

// ==================================================================
// POST ITEM (ĐÃ SỬA LỖI: Controller là tùy chọn)
// ==================================================================
class PostItem extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;

  // --- SỬA: Thêm dấu ? để cho phép null ---
  final PostController? controller;
  // ---------------------------------------

  const PostItem({
    Key? key,
    required this.postSnapshot,
    this.controller, // Không còn required
  }) : super(key: key);

  @override
  State<PostItem> createState() => _PostItemState();
}

class _PostItemState extends State<PostItem> {
  late PostController _controller; // Biến nội bộ
  late PageController _pageController;
  late PostModel _post;
  int _likeCount = 0;
  bool _isLiked = false;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();

    // --- SỬA: Nếu widget.controller null thì tự tạo mới ---
    _controller = widget.controller ?? PostController();
    // -----------------------------------------------------

    _controller.fetchCurrentUsername();
    _pageController = PageController();
    _updateLocalState();
  }

  void _updateLocalState() {
    _post = PostModel.fromSnapshot(widget.postSnapshot);
    _likeCount = _post.likes.length;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    _isLiked = currentUid != null && _post.likes.contains(currentUid);
  }

  @override
  void didUpdateWidget(covariant PostItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.postSnapshot != oldWidget.postSnapshot) {
      setState(() {
        _updateLocalState();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleLike() async {
    final previousLiked = _isLiked;
    final previousCount = _likeCount;

    setState(() {
      if (_isLiked) {
        _likeCount--;
        _isLiked = false;
      } else {
        _likeCount++;
        _isLiked = true;
      }
    });

    try {
      // Dùng biến nội bộ _controller thay vì widget.controller
      await _controller.toggleLike(context, _post, previousLiked);
    } catch (e) {
      if (mounted) {
        setState(() {
          _likeCount = previousCount;
          _isLiked = previousLiked;
        });
      }
    }
  }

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
                _buildOptionItem(icon: Icons.edit_outlined, text: "Chỉnh sửa bài viết", onTap: () => PostFunctionsController.editPost(context), bgColor: itemBackgroundColor, colorScheme: colorScheme),
                _buildOptionItem(icon: Icons.privacy_tip_outlined, text: "Thay đổi trạng thái", onTap: () => PostFunctionsController.changeStatus(context), bgColor: itemBackgroundColor, colorScheme: colorScheme),
              ],

              if (currentUser != null)
                _buildOptionItem(icon: Icons.bookmark_border_outlined, text: "Lưu bài viết", onTap: () => PostFunctionsController.savePost(context, _post.id), bgColor: itemBackgroundColor, colorScheme: colorScheme),

              if (_post.content.isNotEmpty)
                _buildOptionItem(icon: Icons.copy_outlined, text: "Sao chép văn bản", onTap: () => PostFunctionsController.copyText(context, _post.content), bgColor: itemBackgroundColor, colorScheme: colorScheme),

              if (_post.imageUrls.isNotEmpty)
                _buildOptionItem(icon: Icons.download_outlined, text: "Tải xuống hình ảnh", onTap: () => PostFunctionsController.downloadImage(context, _post.imageUrls), bgColor: itemBackgroundColor, colorScheme: colorScheme),

              if (isOwner)
                _buildOptionItem(icon: Icons.delete_outline, text: "Xóa bài viết", onTap: () => PostFunctionsController.handleDelete(context, _post.id), bgColor: itemBackgroundColor, colorScheme: colorScheme, textColor: Colors.redAccent, iconColor: Colors.redAccent),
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
            Row(
              children: [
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
            if (_post.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: ExpandableText(
                  _post.content,
                  trimLines: 3,
                ),
              ),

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
                        onPageChanged: (int page) => setState(() { _currentPage = page; }),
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
            Row(
              children: [
                Expanded(flex: 5, child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                  onPressed: _handleLike,
                  icon: Icon(_isLiked ? Icons.thumb_up : Icons.thumb_up_outlined, size: 20, color: _isLiked ? colorScheme.primary : defaultActionColor),
                  label: Text('like'.tr(context), style: TextStyle(color: _isLiked ? colorScheme.primary : defaultActionColor), overflow: TextOverflow.ellipsis),
                ))),
                Expanded(flex: 6, child: Align(alignment: Alignment.center, child: TextButton.icon(
                  onPressed: () => _showCommentWindow(),
                  icon: Icon(Icons.comment_outlined, size: 20, color: defaultActionColor),
                  label: Text('comment'.tr(context), style: TextStyle(color: defaultActionColor), overflow: TextOverflow.ellipsis),
                ))),
                Expanded(flex: 5, child: Align(alignment: Alignment.centerRight, child: TextButton.icon(
                  onPressed: (){ },
                  icon: Icon(Icons.share_outlined, size: 20, color: defaultActionColor),
                  label: Text('share'.tr(context), style: TextStyle(color: defaultActionColor), overflow: TextOverflow.ellipsis),
                ))),
              ],
            ),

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
}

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

class ExpandableText extends StatefulWidget {
  const ExpandableText(
    this.text, {
    Key? key,
    this.trimLines = 3,
    this.style,
  }) : super(key: key);

  final String text;
  final int trimLines;
  final TextStyle? style;

  @override
  ExpandableTextState createState() => ExpandableTextState();
}

class ExpandableTextState extends State<ExpandableText> {
  bool _readMore = true;

  void _onTapLink() {
    setState(() => _readMore = !_readMore);
  }

  @override
  Widget build(BuildContext context) {
    final DefaultTextStyle defaultTextStyle = DefaultTextStyle.of(context);
    final colorClickableText = Colors.blue;
    final widgetColor = Colors.black;
    TextStyle style = widget.style ?? defaultTextStyle.style;

    TextSpan link = TextSpan(
        text: _readMore ? "... xem thêm" : " rút gọn",
        style: style.copyWith(
          color: colorClickableText,
        ),
        recognizer: TapGestureRecognizer()..onTap = _onTapLink);

    Widget result = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        assert(constraints.hasBoundedWidth);
        final double maxWidth = constraints.maxWidth;
        // Create a TextSpan with data
        final text = TextSpan(
          text: widget.text,
          style: style,
        );
        // Layout and measure link
        TextPainter textPainter = TextPainter(
          text: link,
          textDirection: TextDirection.rtl,
          // better to pass this from master widget if ltr and rtl both supported
          maxLines: widget.trimLines,
          ellipsis: '...',
        );
        textPainter.layout(minWidth: constraints.minWidth, maxWidth: maxWidth);
        final linkSize = textPainter.size;
        // Layout and measure text
        textPainter.text = text;
        textPainter.layout(minWidth: constraints.minWidth, maxWidth: maxWidth);
        final textSize = textPainter.size;
        // Get the endIndex of data
        int? endIndex;
        if (textPainter.didExceedMaxLines) {
          final pos = textPainter.getPositionForOffset(Offset(
            textSize.width - linkSize.width,
            textSize.height,
          ));
          endIndex = textPainter.getOffsetBefore(pos.offset);
        }
        var textSpan;
        if (textPainter.didExceedMaxLines) {
          textSpan = TextSpan(
            text: _readMore ? widget.text.substring(0, endIndex) : widget.text,
            style: style.copyWith(color: widgetColor),
            children: <TextSpan>[link],
          );
        } else {
          textSpan = TextSpan(
            text: widget.text,
            style: style,
          );
        }
        return RichText(
          softWrap: true,
          overflow: TextOverflow.clip,
          text: textSpan,
        );
      },
    );
    return result;
  }
}