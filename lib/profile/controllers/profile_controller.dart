// profile_controller.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hypergram/options/views/options_view.dart';
import '/user/views/login_view.dart'; // Import Login View mới
import '/user/views/register_view.dart';
import '/profile/views/edit_profile_view.dart';
import '/follow/views/follow_view.dart';
import '/post/views/create_post_view.dart';

class ProfileController {
  // 1. STREAMS
  Stream<User?> get authStateChanges => FirebaseAuth.instance.authStateChanges();

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfileStream(String uid) {
    return FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserPostsStream(String uid) {
    return FirebaseFirestore.instance
        .collection('posts')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // 2. NAVIGATION
  void navigateToOptions(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const OptionsPage()));
  }

  void navigateToLogin(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
  }

  void navigateToRegister(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const Register()));
  }

  void navigateToEditProfile(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfilePage()));
  }

  void navigateToFollowPage(BuildContext context, int initialIndex) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => FollowPage(initialIndex: initialIndex)));
  }

  // Hàm chuyển đến trang đăng bài
  void navigateToCreatePost(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const CreatePostPage()));
  }
}