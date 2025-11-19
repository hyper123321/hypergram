import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '/services/localization/stringextensions.dart';
import 'package:flutter/services.dart';
import 'mediaview.dart';
import '/services/utils/timeformat.dart'; // Sửa đường dẫn
import 'package:hypergram/services/utils/toastutil.dart'; // Sửa đường dẫn
import 'commentwindows.dart';
import 'commenttile.dart';
import 'postfunction.dart'; // Sửa đường dẫn (nếu cần)

class DetailPostPage extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;
  const DetailPostPage({Key? key, required this.postSnapshot}) : super(key: key);

  @override
  State<DetailPostPage> createState() => _DetailPostPageState();
}

class _DetailPostPageState extends State<DetailPostPage> {

  int _likeCount = 0;
  bool _isLiked = false;
  User? _currentUser;
  String _currentUserDisplayName = "Ai đó";

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _updateLikeState();
    _getCurrentUsername();
  }

  void _getCurrentUsername() async {
    if (_currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).get();
      if (doc.exists && doc.data() != null && mounted) {
        final data = doc.data()! as Map<String, dynamic>;
        setState(() {
          _currentUserDisplayName = data['displayName'] ?? "Ai đó";
        });
      }
    } catch (e) {
      print("Lỗi lấy tên user (detailspost.dart): $e");
    }
  }

  void _updateLikeState() {
    if (!widget.postSnapshot.exists || widget.postSnapshot.data() == null) return;
    final postData = widget.postSnapshot.data()!;
    final List<dynamic> likes = postData['likes'] ?? [];
    if (mounted) {
      setState(() {
        _likeCount = likes.length;
        _isLiked = _currentUser != null && likes.contains(_currentUser!.uid);
      });
    }
  }

  Future<void> _sendNotification(String targetUserId, String type, {String? postId, String? preview}) async {
    if (_currentUser == null || _currentUser!.uid == targetUserId) return;
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(targetUserId)
          .collection('userNotifications')
          .add({
        'type': type,
        'fromUserId': _currentUser!.uid,
        'fromUsername': _currentUserDisplayName,
        'postId': postId,
        'commentPreview': preview,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    } catch (e) {
      print("Lỗi khi gửi thông báo (Firestore): $e");
    }
  }

  Future<void> _toggleLike() async {
    if (_currentUser == null) {
      ToastUtil.showErrorToast('loginRequiredToLikePost'.tr(context));
      return;
    }
    final postRef = FirebaseFirestore.instance.collection('posts').doc(widget.postSnapshot.id);
    final postData = widget.postSnapshot.data();
    if (postData == null) return;
    final String postOwnerUserId = postData['userId'] ?? '';
    bool currentlyLiked = _isLiked;
    int currentLikeCount = _likeCount;
    setState(() {
      if (currentlyLiked) {
        _likeCount--;
        _isLiked = false;
      } else {
        _likeCount++;
        _isLiked = true;
      }
    });
    try {
      await postRef.update({
        'likes': currentlyLiked
            ? FieldValue.arrayRemove([_currentUser!.uid])
            : FieldValue.arrayUnion([_currentUser!.uid])
      });
      if (!currentlyLiked && _currentUser!.uid != postOwnerUserId) {
        _sendNotification(postOwnerUserId, 'like', postId: widget.postSnapshot.id);
      }
    } catch (e) {
      print('Lỗi cập nhật like: $e');
      if (mounted) {
        setState(() {
          _likeCount = currentLikeCount;
          _isLiked = currentlyLiked;
        });
        ToastUtil.showErrorToast('errorLikingPost'.tr(context));
      }
    }
  }

  void _openCommentPopup({String? replyToUsername}) {
    final postData = widget.postSnapshot.data()!;
    final String postOwnerId = postData['userId'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentInputSheet(
        postId: widget.postSnapshot.id,
        postOwnerId: postOwnerId,
        initialReplyToUsername: replyToUsername,
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  // --- SỬA LỖI TRUYỀN THAM SỐ ---
  void _showPostOptionsSheet(BuildContext context) {
    final postData = widget.postSnapshot.data();
    if (postData == null) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    final bool isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isOwner = (currentUser?.uid == postData['userId']);
    final String content = postData['content'] ?? '';
    final List<dynamic> imageUrls = postData['imageUrls'] ?? [];
    final bool hasText = content.isNotEmpty;
    final bool hasImage = imageUrls.isNotEmpty;

    Widget _buildOptionItem({required IconData icon, required String text, required VoidCallback onTap, Color? textColor, Color? iconColor}) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        decoration: BoxDecoration(
          color: itemBackgroundColor,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: ListTile(
          leading: Icon(icon, color: iconColor ?? colorScheme.onSurfaceVariant),
          title: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: textColor ?? colorScheme.onSurface,
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          onTap: onTap,
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final double bottomPadding = MediaQuery.of(sheetContext).padding.bottom;
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(sheetContext).scaffoldBackgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
          ),
          padding: EdgeInsets.only(
              top: 16.0, left: 16.0, right: 16.0,
              bottom: 16.0 + bottomPadding
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16.0),
                decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2.0)),
              ),

              if (isOwner) ...[
                _buildOptionItem(icon: Icons.edit_outlined, text: "Chỉnh sửa bài viết", onTap: () => PostFunctions.editPost(context)),
                _buildOptionItem(icon: Icons.privacy_tip_outlined, text: "Thay đổi trạng thái", onTap: () => PostFunctions.changeStatus(context)),
              ],
              if (currentUser != null)
              // SỬA: Thêm postId
                _buildOptionItem(icon: Icons.bookmark_border_outlined, text: "Lưu bài viết", onTap: () => PostFunctions.savePost(context, widget.postSnapshot.id)),
              if (hasText)
                _buildOptionItem(icon: Icons.copy_outlined, text: "Sao chép văn bản", onTap: () => PostFunctions.copyText(context, content)),
              if (hasImage)
              // SỬA: Thêm imageUrls
                _buildOptionItem(icon: Icons.download_outlined, text: "Tải xuống hình ảnh", onTap: () => PostFunctions.downloadImage(context, imageUrls)),
              if (isOwner)
                _buildOptionItem(
                    icon: Icons.delete_outline,
                    text: "Xóa bài viết",
                    onTap: () => PostFunctions.deletePost(context, widget.postSnapshot.id, onAfterDelete: () {
                      if (Navigator.canPop(context)) Navigator.pop(context);
                    }),
                    textColor: Colors.redAccent,
                    iconColor: Colors.redAccent
                ),
            ],
          ),
        );
      },
    );
  }
  // --- KẾT THÚC SỬA ---


  @override
  Widget build(BuildContext context) {
    final postId = widget.postSnapshot.id;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Bài đăng", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            icon: Icon(Icons.more_horiz),
            onPressed: () {
              _showPostOptionsSheet(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await Future.delayed(const Duration(seconds: 1));
                if (mounted) setState(() {});
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                children: [
                  PostItem_Detail(
                    postSnapshot: widget.postSnapshot,
                    isLiked: _isLiked,
                    likeCount: _likeCount,
                    onToggleLike: _toggleLike,
                    onCommentTapped: () => _openCommentPopup(),
                  ),
                  const SizedBox(height: 24),

                  Text('comments'.tr(context), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 16),

                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('comments')
                        .where('postId', isEqualTo: postId)
                        .orderBy('createdAt', descending: false)
                        .snapshots(),
                    builder: (context, commentSnapshot) {
                      if (commentSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                      }
                      if (commentSnapshot.hasError) {
                        print("Lỗi tải bình luận: ${commentSnapshot.error}");
                        return Center(child: Text('errorLoadComments'.tr(context)));
                      }
                      if (!commentSnapshot.hasData || commentSnapshot.data!.docs.isEmpty) {
                        return Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('noCommentsYet'.tr(context))));
                      }

                      final commentDocs = commentSnapshot.data!.docs;

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: commentDocs.length,
                        itemBuilder: (context, index) {
                          return CommentTile(
                            commentDoc: commentDocs[index],
                            onReply: (username) => _openCommentPopup(replyToUsername: username),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          InkWell(
            onTap: () => _openCommentPopup(),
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

//  --- WIDGET POSTITEM_DETAIL (HIỂN THỊ CHI TIẾT BÀI ĐĂNG) ---
class PostItem_Detail extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> postSnapshot;
  final bool isLiked;
  final int likeCount;
  final VoidCallback onToggleLike;
  final VoidCallback onCommentTapped;

  const PostItem_Detail({
    Key? key,
    required this.postSnapshot,
    required this.isLiked,
    required this.likeCount,
    required this.onToggleLike,
    required this.onCommentTapped,
  }) : super(key: key);

  @override
  State<PostItem_Detail> createState() => _PostItem_DetailState();
}

class _PostItem_DetailState extends State<PostItem_Detail> {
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
      case 'followers':
        icon = Icons.group_outlined;
        textKey = 'followers';
        color = Colors.green;
        break;
      case 'private':
        icon = Icons.lock_outline;
        textKey = 'private';
        color = Colors.redAccent;
        break;
      case 'public':
      default:
        icon = Icons.public_outlined;
        textKey = 'public';
        color = Colors.blue;
        break;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Text(
            '•',
            style: TextStyle(fontSize: 12, color: defaultColor, fontWeight: FontWeight.bold),
          ),
        ),
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          textKey.tr(context),
          style: TextStyle(fontSize: 12, color: color),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.postSnapshot.exists || widget.postSnapshot.data() == null) return const SizedBox.shrink();
    final postData = widget.postSnapshot.data()!;
    final colorScheme = Theme.of(context).colorScheme;
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final Color defaultActionColor = Colors.grey.shade600;

    final String username = postData['username'] ?? 'anonymousUser'.tr(context);
    final Timestamp? timestamp = postData['createdAt'];

    final String date = timestamp != null
        ? TimeFormatter.formatTimestamp(timestamp.toDate())
        : 'unknownDate'.tr(context);

    final String content = postData['content'] ?? '';
    final List<dynamic> imageUrls = postData['imageUrls'] ?? [];
    final bool hasImages = imageUrls.isNotEmpty;
    final int likeCount = widget.likeCount;
    final bool isLikedByCurrentUser = widget.isLiked;
    final String privacy = postData['privacy'] ?? 'public';
    final String userId = postData['userId'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
                  builder: (context, userSnapshot) {
                    String avatarUrl = '';
                    String displayChar = '?';
                    if (username.isNotEmpty) displayChar = username.substring(0, 1).toUpperCase();

                    if (userSnapshot.hasData && userSnapshot.data!.exists) {
                      final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
                      if (userData != null) {
                        avatarUrl = userData['avatarUrl'] ?? '';
                      }
                    }

                    return CircleAvatar(
                      radius: 20,
                      backgroundColor: colorScheme.primaryContainer,
                      backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl.isEmpty
                          ? Text(displayChar, style: TextStyle(color: colorScheme.onPrimaryContainer))
                          : null,
                    );
                  }
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Row(
                      children: [
                        Text(date, style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                        _buildPrivacyIndicator(privacy, context),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(content, style: const TextStyle(fontSize: 15)),
            ),

          if (hasImages)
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
                      itemCount: imageUrls.length,
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(
                                builder: (context) => MediaViewPage(
                                  imageUrls: imageUrls.cast<String>(),
                                  initialIndex: index,
                                )
                            ));
                          },
                          child: Image.network(
                            imageUrls[index],
                            height: 250,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Center(child: CircularProgressIndicator());
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Center(child: Icon(Icons.broken_image));
                            },
                          ),
                        );
                      },
                      onPageChanged: (int page) {
                        setState(() {
                          _currentPage = page;
                        });
                      },
                    ),

                    if (imageUrls.length > 1)
                      Positioned(
                        top: 8.0,
                        right: 8.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(20.0),
                          ),
                          child: Text(
                            "${_currentPage + 1}/${imageUrls.length}",
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),
          if (likeCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Icon(Icons.thumb_up, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text( '$likeCount', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(flex: 5, child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                onPressed: widget.onToggleLike,
                icon: Icon(isLikedByCurrentUser ? Icons.thumb_up : Icons.thumb_up_outlined, size: 20, color: isLikedByCurrentUser ? colorScheme.primary : defaultActionColor),
                label: Text('like'.tr(context), style: TextStyle(color: isLikedByCurrentUser ? colorScheme.primary : defaultActionColor), overflow: TextOverflow.ellipsis),
              ))),
              Expanded(flex: 6, child: Align(alignment: Alignment.center, child: TextButton.icon(
                onPressed: widget.onCommentTapped,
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