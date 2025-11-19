import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/localization/applocalizations.dart';
import '/services/utils/toastutil.dart';
import '/services/api/api.dart';

class CommentInputSheet extends StatefulWidget {
  final String postId;
  final String postOwnerId;
  final String? initialReplyToUsername;

  const CommentInputSheet({
    Key? key,
    required this.postId,
    required this.postOwnerId,
    this.initialReplyToUsername,
  }) : super(key: key);

  @override
  State<CommentInputSheet> createState() => _CommentInputSheetState();
}

class _CommentInputSheetState extends State<CommentInputSheet> {
  final _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isSending = false;
  User? _currentUser;
  String _currentUserDisplayName = "Ai đó";
  String? _replyingToUsername;

  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _getCurrentUsername();

    _replyingToUsername = widget.initialReplyToUsername;
    if (_replyingToUsername != null) {
      _commentController.text = "@$_replyingToUsername ";
      _commentController.selection = TextSelection.fromPosition(
          TextPosition(offset: _commentController.text.length));
    }


    _commentController.addListener(_updateSendButtonState);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  void _updateSendButtonState() {
    if (!mounted) return;
    final bool canSendNow = _commentController.text.trim().isNotEmpty;
    if (canSendNow != _canSend) {
      setState(() {
        _canSend = canSendNow;
      });
    }
  }

  void _getCurrentUsername() async {
    if (_currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).get();
      if (doc.exists && doc.data() != null && mounted) {
        setState(() {
          _currentUserDisplayName = (doc.data()! as Map<String, dynamic>)['displayName'] ?? "Ai đó";
        });
      }
    } catch (e) {
      print("Lỗi lấy tên user: $e");
    }
  }

  @override
  void dispose() {
    _commentController.removeListener(_updateSendButtonState); // SỬA: Xóa listener
    _commentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }


  Future<void> _submitComment() async {
    final localizations = AppLocalizations.of(context);
    if (_currentUser == null) {
      ToastUtil.showErrorToast(localizations.translate('loginRequiredToComment'));
      return;
    }

    if (!_canSend || _isSending) return;

    final content = _commentController.text.trim();
    setState(() { _isSending = true; });

    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).get();
      String avatarUrl = '';
      if (userDoc.exists && userDoc.data() != null) {
        avatarUrl = (userDoc.data() as Map<String, dynamic>)['avatarUrl'] ?? '';
      }

      String finalContent = content;
      if (_replyingToUsername != null && !content.startsWith("@$_replyingToUsername")) {
        finalContent = "@$_replyingToUsername $content";
      }

      await FirebaseFirestore.instance.collection('comments').add({
        'postId': widget.postId,
        'userId': _currentUser!.uid,
        'username': _currentUserDisplayName,
        'avatarUrl': avatarUrl,
        'commentText': finalContent,
        'createdAt': FieldValue.serverTimestamp(),
        'likes': [],
      });

      await FirebaseFirestore.instance.collection('posts').doc(widget.postId).update({
        'commentCount': FieldValue.increment(1)
      });

      if (_currentUser!.uid != widget.postOwnerId) {
        _sendNotification(widget.postOwnerId, 'comment', postId: widget.postId, preview: finalContent);
      }

      if (mounted) {
        ToastUtil.showToast(localizations.translate('commentPosted'));
        Navigator.pop(context);
      }

    } catch (e) {
      print("Lỗi comment: $e");
      if (mounted) ToastUtil.showErrorToast(localizations.translate('errorPostingComment') + ": $e");
      setState(() { _isSending = false; });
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
      print("Lỗi gửi thông báo: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color inputFillColor = isLightMode ? Colors.grey[200]! : Colors.grey[800]!;
    final localizations = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12.0, bottom: 8.0),
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2.0),
            ),
          ),


          //  THANH NHẬP LIỆU
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                // Avatar người dùng hiện tại
                StreamBuilder<DocumentSnapshot>(
                    stream: _currentUser != null
                        ? FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).snapshots()
                        : null,
                    builder: (context, snapshot) {
                      String myAvatar = '';
                      if (snapshot.hasData && snapshot.data!.exists) {
                        myAvatar = (snapshot.data!.data() as Map<String, dynamic>)['avatarUrl'] ?? '';
                      }
                      return CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.grey[300],
                        backgroundImage: myAvatar.isNotEmpty ? NetworkImage(myAvatar) : null,
                        child: myAvatar.isEmpty ? Icon(Icons.person, size: 20, color: Colors.grey[600]) : null,
                      );
                    }
                ),
                const SizedBox(width: 12),
                // Ô nhập
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    focusNode: _focusNode,
                    minLines: 1,
                    maxLines: 5,
                    decoration: InputDecoration(
                        hintText: _replyingToUsername != null
                            ? "Trả lời @$_replyingToUsername..."
                            : localizations.translate('writeCommentHint'),
                        filled: true,
                        fillColor: inputFillColor,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: _replyingToUsername != null
                            ? IconButton(
                          icon: Icon(Icons.close, size: 16),
                          onPressed: () {
                            setState(() {
                              _replyingToUsername = null;
                              _commentController.clear();
                            });
                          },
                        )
                            : null
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_canSend && !_isSending) ? (_) => _submitComment() : null,
                  ),
                ),
                const SizedBox(width: 8),
                // Nút Gửi
                _isSending
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(
                  icon: Icon(
                      Icons.send_rounded,
                      color: _canSend ? Theme.of(context).colorScheme.primary : Colors.grey
                  ),
                  onPressed: _canSend ? _submitComment : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}