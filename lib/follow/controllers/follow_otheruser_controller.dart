import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FollowOtherUserController extends ChangeNotifier {
  final String userId; // The user whose lists we are viewing
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Data for the user being viewed
  List<Map<String, dynamic>> _followers = [];
  List<Map<String, dynamic>> get followers => _followers;

  List<Map<String, dynamic>> _following = [];
  List<Map<String, dynamic>> get following => _following;

  String _username = '';
  String get username => _username;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  // Data for the currently logged-in user
  String? get currentUserId => _auth.currentUser?.uid;
  Set<String> _myFollowingIds = {};
  Set<String> get myFollowingIds => _myFollowingIds;
  Set<String> _myPendingRequests = {};
  Set<String> get myPendingRequests => _myPendingRequests;


  FollowOtherUserController(this.userId);

  Future<void> init() async {
    if (!_isLoading) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      // Fetch data for the target user (whose profile we're viewing)
      final userDocFuture = _firestore.collection('users').doc(userId).get();

      // Fetch data for the current logged-in user
      Future<void> fetchMyData() async {
        if (currentUserId == null) return;
        final myUserDoc = await _firestore.collection('users').doc(currentUserId!).get();
        if (myUserDoc.exists) {
          _myFollowingIds = Set<String>.from(myUserDoc.data()?['friends'] ?? []);
        }
        final myPendingRequestsSnapshot = await _firestore.collection('followrequests').where('senderId', isEqualTo: currentUserId).get();
        _myPendingRequests = myPendingRequestsSnapshot.docs.map((doc) => doc['receiverId'] as String).toSet();
      }

      final userDoc = await userDocFuture;

      if (userDoc.exists) {
        final data = userDoc.data()!;
        _username = data['username'] ?? 'User';

        final List<String> followerIds = List<String>.from(data['followers'] ?? []);
        final List<String> followingIds = List<String>.from(data['friends'] ?? []);

        // Fetch user details for followers/following lists, and fetch current user's data concurrently
        final results = await Future.wait([
          _getUsersFromIds(followerIds),
          _getUsersFromIds(followingIds),
          fetchMyData(),
        ]);

        _followers = results[0] as List<Map<String, dynamic>>;
        _following = results[1] as List<Map<String, dynamic>>;
      } else {
        // If target user doesn't exist, still fetch current user's data to avoid errors
        await fetchMyData();
      }
    } catch (e) {
      print("Error fetching user follow data: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleFollow(String targetUserId, String targetAccountType, bool amIFollowing) async {
    if (currentUserId == null || currentUserId == targetUserId) return;

    final myUserRef = _firestore.collection('users').doc(currentUserId!);
    final targetUserRef = _firestore.collection('users').doc(targetUserId);
    final requestQuery = _firestore.collection('followrequests').where('senderId', isEqualTo: currentUserId).where('receiverId', isEqualTo: targetUserId);

    // To remove a pending request if unfollowing
    final isPending = _myPendingRequests.contains(targetUserId);

    if (amIFollowing) {
      // --- Unfollow Action ---
      _myFollowingIds.remove(targetUserId);
      myUserRef.update({'friends': FieldValue.arrayRemove([targetUserId])});
      targetUserRef.update({'followers': FieldValue.arrayRemove([currentUserId])});
    } else if (isPending) {
      // --- Cancel Follow Request Action ---
      _myPendingRequests.remove(targetUserId);
      final requestSnapshot = await requestQuery.get();
      for (var doc in requestSnapshot.docs) {
        doc.reference.delete();
      }
    }
    else {
      // --- Follow or Request Action ---
      if (targetAccountType == 'private') {
        _myPendingRequests.add(targetUserId);
        final requestSnapshot = await requestQuery.get();
        if (requestSnapshot.docs.isEmpty) {
          _firestore.collection('followrequests').add({
            'senderId': currentUserId,
            'receiverId': targetUserId,
            'status': 'pending',
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      } else {
        _myFollowingIds.add(targetUserId);
        myUserRef.update({'friends': FieldValue.arrayUnion([targetUserId])});
        targetUserRef.update({'followers': FieldValue.arrayUnion([currentUserId])});
      }
    }
    notifyListeners();
  }


  Future<List<Map<String, dynamic>>> _getUsersFromIds(List<String> userIds) async {
    if (userIds.isEmpty) return [];
    final List<Map<String, dynamic>> users = [];
    try {
      // Firestore 'in' queries are limited to 10 items, so we chunk the requests.
      var chunks = <List<String>>[];
      for (var i = 0; i < userIds.length; i += 10) {
        chunks.add(
          userIds.sublist(i, i + 10 > userIds.length ? userIds.length : i + 10),
        );
      }
      for (var chunk in chunks) {
        if (chunk.isEmpty) continue;
        final querySnapshot = await _firestore.collection('users').where(FieldPath.documentId, whereIn: chunk).get();
        for (var doc in querySnapshot.docs) {
          Map<String, dynamic> userData = doc.data();
          userData['uid'] = doc.id;
          users.add(userData);
        }
      }
    } catch (e) {
      print("Error getting users from IDs: $e");
    }
    return users;
  }
}
