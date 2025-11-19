// media_view_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';

import '/post/controllers/media_view_controller.dart';
// import 'media_view_model.dart';

class MediaViewPage extends StatelessWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const MediaViewPage({
    Key? key,
    required this.imageUrls,
    this.initialIndex = 0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MediaViewController(),
      child: _MediaViewContent(imageUrls: imageUrls, initialIndex: initialIndex),
    );
  }
}

class _MediaViewContent extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const _MediaViewContent({
    Key? key,
    required this.imageUrls,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<_MediaViewContent> createState() => _MediaViewContentState();
}

class _MediaViewContentState extends State<_MediaViewContent> {

  @override
  void initState() {
    super.initState();
    context.read<MediaViewController>().init(widget.imageUrls, widget.initialIndex);
  }

  // Hàm hiển thị Option Sheet (View Only)
  void _showOptionsSheet(BuildContext context, MediaViewController controller) {
    final bool isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color sheetBackgroundColor = Theme.of(context).scaffoldBackgroundColor;
    final Color itemBackgroundColor = isLightMode ? Colors.grey[100]! : Colors.grey[850]!;
    final Color textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
    final Color iconColor = Theme.of(context).iconTheme.color ?? Colors.black;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final double bottomPadding = MediaQuery.of(sheetContext).padding.bottom;
        return Container(
          decoration: BoxDecoration(
            color: sheetBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16.0)),
          ),
          padding: EdgeInsets.only(top: 16.0, left: 16.0, right: 16.0, bottom: 16.0 + bottomPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2.0))),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(color: itemBackgroundColor, borderRadius: BorderRadius.circular(12.0)),
                child: ListTile(
                  leading: Icon(Icons.download_outlined, color: iconColor),
                  title: Text("Lưu về máy", style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                  onTap: () => controller.saveImageToGallery(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MediaViewController>();
    final controllerRead = context.read<MediaViewController>();
    final model = controller.model;

    // Logic khóa cuộn khi đang Zoom
    final ScrollPhysics pageViewPhysics = model.isZoomedIn
        ? const NeverScrollableScrollPhysics()
        : const PageScrollPhysics();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. PAGEVIEW & INTERACTIVE VIEWER
          GestureDetector(
            onTap: () {
              if (model.isZoomControlsVisible) controllerRead.toggleZoomControls();
            },
            child: PageView.builder(
              controller: controller.pageController,
              itemCount: model.imageUrls.length,
              physics: pageViewPhysics,
              onPageChanged: controllerRead.onPageChanged,
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  transformationController: controller.transformationController,
                  minScale: 1.0,
                  maxScale: 8.0,
                  onInteractionEnd: controllerRead.onInteractionEnd,
                  child: SizedBox.expand(
                    child: Image.network(
                      model.imageUrls[index],
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator(color: Colors.white)),
                      errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image, color: Colors.white, size: 50)),
                    ),
                  ),
                );
              },
            ),
          ),

          // 2. LỚP PHỦ GIAO DIỆN (OVERLAY)
          SafeArea(
            child: Stack(
              children: [
                // Nút Quay lại
                Positioned(
                  top: 10.0, left: 16.0,
                  child: _GlassButton(icon: Icons.arrow_back, onPressed: () => Navigator.pop(context)),
                ),

                // Zoom % và Menu
                Positioned(
                  top: 10.0, right: 16.0,
                  child: Row(
                    children: [
                      if (model.isZoomedIn) _GlassText(text: model.zoomPercentText),
                      if (model.isZoomedIn) const SizedBox(width: 8),
                      _GlassButton(icon: Icons.more_vert, onPressed: () => _showOptionsSheet(context, controllerRead)),
                    ],
                  ),
                ),

                // Chỉ báo trang (1/3)
                if (model.imageUrls.length > 1 && !model.isZoomControlsVisible)
                  Positioned(
                    bottom: 80.0, left: 0, right: 0,
                    child: Center(child: _GlassText(text: model.progressText)),
                  ),

                // Thanh công cụ Zoom
                Positioned(
                  bottom: 10.0, left: 0, right: 0,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                    child: model.isZoomControlsVisible
                        ? Center(
                      key: const ValueKey('fullControls'),
                      child: _GlassZoomControls(
                        onZoomIn: model.canZoomIn ? () => controllerRead.zoomIn(context) : null,
                        onZoomOut: model.isZoomedIn ? () => controllerRead.zoomOut(context) : null,
                        onReset: model.isZoomedIn ? controllerRead.resetZoom : null,
                        onClose: controllerRead.toggleZoomControls,
                        canZoomIn: model.canZoomIn,
                        isZoomedIn: model.isZoomedIn,
                      ),
                    )
                        : Align(
                      key: const ValueKey('singleButton'),
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16.0),
                        child: _GlassButton(icon: Icons.zoom_in, onPressed: controllerRead.toggleZoomControls),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGETS CON (REUSABLE) ---

class _GlassZoomControls extends StatelessWidget {
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final VoidCallback? onReset;
  final VoidCallback onClose;
  final bool canZoomIn;
  final bool isZoomedIn;

  const _GlassZoomControls({
    Key? key,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
    required this.onClose,
    required this.canZoomIn,
    required this.isZoomedIn,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          height: 60, width: 260,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(30.0),
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(icon: const Icon(Icons.zoom_in), color: canZoomIn ? Colors.white : Colors.grey[700], onPressed: onZoomIn),
              IconButton(icon: const Icon(Icons.restart_alt), color: isZoomedIn ? Colors.white : Colors.grey[700], onPressed: onReset),
              IconButton(icon: const Icon(Icons.zoom_out), color: isZoomedIn ? Colors.white : Colors.grey[700], onPressed: onZoomOut),
              IconButton(icon: const Icon(Icons.close), color: Colors.white, onPressed: onClose),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _GlassButton({Key? key, required this.icon, required this.onPressed}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          width: 50, height: 50,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.0),
          ),
          child: IconButton(icon: Icon(icon, color: Colors.white), iconSize: 24.0, onPressed: onPressed),
        ),
      ),
    );
  }
}

class _GlassText extends StatelessWidget {
  final String text;
  const _GlassText({Key? key, required this.text}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.0),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}