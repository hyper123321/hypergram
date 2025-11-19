// create_post_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart'; // Import AppLocalizations
import '/post/controllers/create_post_controller.dart';

class CreatePostPage extends StatelessWidget {
  const CreatePostPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CreatePostController(),
      child: const _CreatePostView(),
    );
  }
}

class _CreatePostView extends StatelessWidget {
  const _CreatePostView({Key? key}) : super(key: key);

  // Map cấu hình Privacy Options
  static const Map<String, Map<String, dynamic>> privacyOptions = {
    'public': {'key': 'public', 'icon': Icons.public, 'color': Colors.blue},
    'followers': {'key': 'followers', 'icon': Icons.group, 'color': Colors.green},
    'private': {'key': 'private', 'icon': Icons.lock, 'color': Colors.redAccent},
  };

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CreatePostController>();
    final controllerRead = context.read<CreatePostController>();
    final model = controller.model;

    final localizations = AppLocalizations.of(context); // Lấy localizations
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;
    final screenHeight = MediaQuery.of(context).size.height;

    final bool canPost = model.charCount > 0 || model.selectedImages.isNotEmpty;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(localizations.translate('createPost'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
        actions: [
          IconButton(
            onPressed: model.isPosting || !canPost || model.isCompressing
                ? null
                : () => controllerRead.submitPost(context),
            icon: model.isPosting || model.isCompressing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey))
                : Icon(Icons.send, color: canPost ? colorScheme.primary : Colors.grey),
            tooltip: localizations.translate('post'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // INPUT TEXT AREA
                Container(
                  height: model.selectedImages.isEmpty ? screenHeight * 0.33 : screenHeight * 0.15,
                  decoration: BoxDecoration(
                    color: itemBackgroundColor,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: TextField(
                    controller: controller.textController,
                    enabled: !model.isPosting && !model.isCompressing,
                    decoration: InputDecoration(
                      hintText: localizations.translate('postHint'),
                      border: InputBorder.none,
                      counterText: '',
                    ),
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4.0, right: 12.0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${model.charCount} ${localizations.translate('characters')}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),

                // IMAGE PREVIEW LIST
                if (model.selectedImages.isNotEmpty)
                  Container(
                    height: 120,
                    padding: const EdgeInsets.only(top: 16.0),
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: model.selectedImages.length,
                      itemBuilder: (context, index) {
                        final imageFile = model.selectedImages[index];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Stack(
                            alignment: Alignment.topRight,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12.0),
                                child: Image.file(imageFile, width: 120, height: 120, fit: BoxFit.cover),
                              ),
                              if (!model.isPosting && !model.isCompressing)
                                Container(
                                  margin: const EdgeInsets.all(4.0),
                                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), shape: BoxShape.circle),
                                  child: InkWell(
                                    onTap: () => controllerRead.removeImage(index),
                                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                                  ),
                                ),
                              if (model.isPosting)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), borderRadius: BorderRadius.circular(12.0)),
                                    child: const Center(child: CircularProgressIndicator()),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                // COMPRESSING INDICATOR
                if (model.isCompressing)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: Column(children: [CircularProgressIndicator(), SizedBox(height: 16), Text("Đang xử lý ảnh...")]),
                    ),
                  ),

                // LOCATION & TAGS PREVIEW
                if (model.selectedLocation != null || model.taggedFriends.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 16.0),
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
                    child: Column(
                      children: [
                        if (model.selectedLocation != null)
                          ListTile(
                            leading: Icon(Icons.location_on, color: colorScheme.primary),
                            title: Text(model.selectedLocation!, style: const TextStyle(fontSize: 14)),
                            trailing: IconButton(icon: const Icon(Icons.close, size: 18), onPressed: controllerRead.clearLocation),
                            dense: true,
                          ),
                        if (model.taggedFriends.isNotEmpty)
                          ListTile(
                            leading: Icon(Icons.person, color: colorScheme.primary),
                            title: Text(
                                model.taggedFriends.values.take(2).join(', ') +
                                    (model.taggedFriends.length > 2 ? ' và ${model.taggedFriends.length - 2} người khác' : ''),
                                style: const TextStyle(fontSize: 14)
                            ),
                            trailing: IconButton(icon: const Icon(Icons.close, size: 18), onPressed: controllerRead.clearTaggedFriends),
                            dense: true,
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // PRIVACY SELECTOR
                Container(
                  decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    onTap: (model.isPosting || model.isCompressing)
                        ? null
                        : () => _showPrivacySheet(context, controllerRead),
                    title: Text(localizations.translate('postStatus'), style: const TextStyle(fontWeight: FontWeight.w500)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          privacyOptions[model.selectedPrivacy]!['icon'],
                          color: privacyOptions[model.selectedPrivacy]!['color'],
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          localizations.translate(privacyOptions[model.selectedPrivacy]!['key']),
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.expand_more, color: Colors.grey),
                      ],
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                  ),
                ),

                // FOLLOWERS PRIVACY OPTIONS
                if (model.selectedPrivacy == 'followers')
                  Container(
                    margin: const EdgeInsets.only(top: 8.0),
                    decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text("Chọn người theo dõi", style: TextStyle(fontWeight: FontWeight.w500)),
                          subtitle: const Text("Chỉ người được chọn mới thấy", style: TextStyle(fontSize: 12)),
                          value: model.enableSelectedFollowers,
                          onChanged: (val) => controllerRead.toggleSelectedFollowers(val),
                        ),
                        if (model.enableSelectedFollowers)
                          ListTile(
                            title: const Text("Chọn trong danh sách", style: TextStyle(fontWeight: FontWeight.w500)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("${model.selectedFollowers.length} người", style: TextStyle(color: colorScheme.onSurfaceVariant)),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                              ],
                            ),
                            onTap: () => controllerRead.openFollowerSelectionPage(context, 'selected'),
                          ),
                        SwitchListTile(
                          title: const Text("Loại trừ người theo dõi", style: TextStyle(fontWeight: FontWeight.w500)),
                          subtitle: const Text("Mọi người đều thấy TRỪ người bị chọn", style: TextStyle(fontSize: 12)),
                          value: model.enableExcludedFollowers,
                          onChanged: (val) => controllerRead.toggleExcludedFollowers(val),
                        ),
                        if (model.enableExcludedFollowers)
                          ListTile(
                            title: const Text("Chọn trong danh sách", style: TextStyle(fontWeight: FontWeight.w500)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("${model.excludedFollowers.length} người", style: TextStyle(color: colorScheme.onSurfaceVariant)),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                              ],
                            ),
                            onTap: () => controllerRead.openFollowerSelectionPage(context, 'excluded'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // BOTTOM TOOLBAR
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade300, width: 0.5)),
              color: Theme.of(context).scaffoldBackgroundColor,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildToolButton(context, Icons.photo_library_outlined, 'addPhoto', controllerRead.pickImages, model, localizations),
                _buildToolButton(context, Icons.location_on_outlined, 'addLocation', () => controllerRead.openLocationPicker(context), model, localizations),
                _buildToolButton(context, Icons.alternate_email_outlined, 'tagFriends', () => controllerRead.openTagFriends(context), model, localizations),
                _buildToolButton(context, Icons.emoji_emotions_outlined, 'feelings', () => _showEmojiPicker(context, controllerRead), model, localizations),
              ],
            ),
          )
        ],
      ),
    );
  }

  // --- UI HELPERS ---

  Widget _buildToolButton(BuildContext context, IconData icon, String tooltipKey, VoidCallback onTap, dynamic model, AppLocalizations localizations) {
    final bool disabled = model.isPosting || model.isCompressing;
    return IconButton(
      onPressed: disabled ? null : onTap,
      icon: Icon(icon, color: disabled ? Colors.grey : Theme.of(context).colorScheme.primary),
      tooltip: localizations.translate(tooltipKey),
    );
  }

  void _showPrivacySheet(BuildContext context, CreatePostController controller) {
    final localizations = AppLocalizations.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).padding.bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Theme.of(sheetContext).cardColor, borderRadius: BorderRadius.circular(16.0)),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(localizations.translate('selectPostStatus'), style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                ...privacyOptions.entries.map((entry) {
                  final key = entry.key;
                  final data = entry.value;
                  return ListTile(
                    leading: Icon(data['icon'], color: data['color']),
                    // SỬA LỖI: Dùng localizations.translate thay vì .tr(context)
                    title: Text(localizations.translate(data['key'])),
                    trailing: controller.model.selectedPrivacy == key ? const Icon(Icons.check, color: Colors.blue) : null,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                    onTap: () {
                      controller.setPrivacy(key);
                      Navigator.pop(sheetContext);
                    },
                  );
                }).toList(),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEmojiPicker(BuildContext context, CreatePostController controller) {
    final List<String> emojis = ['😀', '😂', '😍', '🤔', '😢', '😡', '👍', '👎', '❤️', '🔥', '🎉', '🙏', '💯', '✨'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: GridView.builder(
            padding: const EdgeInsets.all(16.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: emojis.length,
            itemBuilder: (context, index) {
              return InkWell(
                onTap: () {
                  controller.insertEmoji(emojis[index]);
                  Navigator.pop(sheetContext);
                },
                child: Center(child: Text(emojis[index], style: const TextStyle(fontSize: 24))),
              );
            },
          ),
        );
      },
    );
  }
}