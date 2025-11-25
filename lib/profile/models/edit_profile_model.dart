// user/models/edit_profile_model.dart
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProfileModel {
  String? username; // <--- ĐÃ SỬA TỪ username
  String? bio;
  String? address;
  DateTime? birthDate;
  String? gender;
  String? avatarUrl;
  bool isPrivateAccount;
  File? pickedAvatar;

  EditProfileModel({
    this.username,
    this.bio,
    this.address,
    this.birthDate,
    this.gender,
    this.avatarUrl,
    this.isPrivateAccount = false,
    this.pickedAvatar,
  });

  factory EditProfileModel.fromMap(Map<String, dynamic> data) {
    return EditProfileModel(
      username: data['username'], // <--- ĐÃ SỬA
      bio: data['bio'],
      address: data['address'],
      birthDate: (data['birthDate'] as Timestamp?)?.toDate(),
      gender: data['gender'],
      avatarUrl: data['avatarUrl'],
      isPrivateAccount: data['accountType'] == 'private',
    );
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'username': username?.trim(), // <--- ĐÃ SỬA
      'bio': bio?.trim(),
      'address': address?.trim(),
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'gender': gender,
      'accountType': isPrivateAccount ? 'private' : 'public',
    };
  }
}