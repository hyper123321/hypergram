import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '/user/views/login_view.dart';
import '/user/views/register_view.dart';
import '../../messages/views/messages_view.dart';
import '../../post/views/create_post_view.dart';
import '../../notification/views/notification_view.dart';

import '/services/localization/applocalizations.dart';

class HomeController {

  // STREAM QUAN TRỌNG: Chỉ đếm documents có isRead == false
  Stream<int> get unreadNotificationCountStream {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('notifications')
        .doc(user.uid)
        .collection('userNotifications')
        .where('isRead', isEqualTo: false) // Lọc chỉ lấy tin chưa đọc
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // ... (Các phần điều hướng bên dưới giữ nguyên như cũ) ...
  void onTapCreatePost(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _navigateToCreatePost(context);
    } else {
      _showLoginRequiredSheet(context);
    }
  }

  void navigateToNotifications(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const NotiPage()));
  }

  void navigateToMessages(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const NhanTinPage()));
  }

  void _navigateToCreatePost(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const CreatePostPage()));
  }

  void _navigateToLogin(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
  }

  void _navigateToRegister(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (context) => const Register()));
  }

  void _showLoginRequiredSheet(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(sheetContext).cardColor, borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(localizations.translate('loginRequiredToPost'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: ElevatedButton(onPressed: () => _navigateToLogin(sheetContext), child: Text(localizations.translate('login')))),
                  const SizedBox(width: 16),
                  Expanded(child: ElevatedButton(onPressed: () => _navigateToRegister(sheetContext), child: Text(localizations.translate('register')))),
                ],
              )
            ],
          ),
        );
      },
    );
  }
}