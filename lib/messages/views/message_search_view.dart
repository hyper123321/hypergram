// messages/views/message_search_view.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/localization/applocalizations.dart';
import '../controllers/messages_controller.dart';
import '../models/messages_model.dart';

class MessageSearchPage extends StatefulWidget {
  const MessageSearchPage({Key? key}) : super(key: key);

  @override
  State<MessageSearchPage> createState() => _MessageSearchPageState();
}

class _MessageSearchPageState extends State<MessageSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final MessagesController _controller = MessagesController();
  String _query = "";

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLightMode = theme.brightness == Brightness.light;
    final Color searchBarColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: (val) => setState(() => _query = val),
          style: const TextStyle(fontSize: 18.0),
          decoration: InputDecoration(
            hintText: "Tìm kiếm người dùng...",
            hintStyle: TextStyle(fontSize: 18.0, color: colorScheme.onSurfaceVariant),
            prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
            suffixIcon: _query.isNotEmpty
                ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); setState(() => _query = ""); })
                : null,
            filled: true,
            fillColor: searchBarColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(30.0), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
            isDense: true,
          ),
        ),
      ),
      body: _query.isEmpty
          ? _buildRecentSearches()
          : _buildSearchResults(),
    );
  }

  Widget _buildSearchResults() {
    return StreamBuilder<QuerySnapshot>(
      // Tìm kiếm theo username
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: _query)
          .where('username', isLessThan: '$_query\uf8ff')
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("Không tìm thấy người dùng."));
        }

        final docs = snapshot.data!.docs;

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final userModel = MessageFriendModel.fromDocument(doc);

            if (userModel.uid == _controller.currentUserId) return const SizedBox.shrink();

            return ListTile(
              leading: CircleAvatar(
                backgroundImage: userModel.avatarUrl.isNotEmpty ? NetworkImage(userModel.avatarUrl) : null,
                child: userModel.avatarUrl.isEmpty ? Text(userModel.username.isNotEmpty ? userModel.username[0] : '?') : null,
              ),
              title: Text(userModel.username, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(userModel.email),
              onTap: () {
                _controller.navigateToChat(context, userModel);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildRecentSearches() {
    return const Center(
      child: Text("Nhập tên để tìm kiếm", style: TextStyle(color: Colors.grey)),
    );
  }
}