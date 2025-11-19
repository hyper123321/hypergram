// create_post_model.dart
import 'dart:io';
import 'package:flutter/material.dart';

class CreatePostModel {
  // Dữ liệu bài đăng
  List<File> selectedImages = [];
  String? selectedLocation;
  Map<String, String> taggedFriends = {}; // {uid: name}

  // Quyền riêng tư
  String selectedPrivacy = 'public'; // 'public', 'followers', 'private'
  bool enableSelectedFollowers = false;
  List<String> selectedFollowers = [];
  bool enableExcludedFollowers = false;
  List<String> excludedFollowers = [];

  // Trạng thái UI
  bool isPosting = false;
  bool isCompressing = false;
  int charCount = 0;

  // Helper để reset dữ liệu
  void reset() {
    selectedImages = [];
    selectedLocation = null;
    taggedFriends = {};
    selectedPrivacy = 'public';
    enableSelectedFollowers = false;
    selectedFollowers = [];
    enableExcludedFollowers = false;
    excludedFollowers = [];
    isPosting = false;
    isCompressing = false;
    charCount = 0;
  }
}