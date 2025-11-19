import 'package:flutter/material.dart';
import 'dart:ui';

class MediaViewPage extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const MediaViewPage({
    Key? key,
    required this.imageUrls,
    this.initialIndex = 0,
  }) : super(key: key);

  @override
  State<MediaViewPage> createState() => _MediaViewPageState();
}

class _MediaViewPageState extends State<MediaViewPage> with TickerProviderStateMixin {
  late PageController _pageController;
  late int _currentPage;

  late TransformationController _transformationController;
  double _currentScale = 1.0;

  final double _iconSize = 32.0;
  bool _isZoomControlsVisible = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);

    _transformationController = TransformationController();
    _transformationController.addListener(() {
      final newScale = _transformationController.value.getMaxScaleOnAxis();
      if (_currentScale.toDouble() != newScale.toDouble()) {
        setState(() {
          _currentScale = newScale;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  //  3 HÀM ĐIỀU KHIỂN ZOOM (GIỚI HẠN 800%) 
  void _zoomIn() {
    double newScale = _currentScale * 1.5;
    if (newScale > 8.0) {
      newScale = 8.0;
    }
    _setZoom(newScale);
  }

  void _zoomOut() {
    double newScale = _currentScale / 1.5;
    if (newScale < 1.0) {
      newScale = 1.0;
    }
    _setZoom(newScale);
  }

  void _resetZoom() {
    _setZoom(1.0);
  }

  void _setZoom(double scale) {
    if (!mounted) return;
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    // Tính toán ma trận để zoom từ tâm màn hình
    final matrix = Matrix4.identity()
      ..translate(screenWidth / 2, screenHeight / 2)
      ..scale(scale)
      ..translate(-screenWidth / 2, -screenHeight / 2);

    _transformationController.value = matrix;

    setState(() {
      _currentScale = scale;
    });
  }

  //  HÀM XỬ LÝ LƯU ẢNH (Placeholder) 
  void _saveImageToGallery() {
    final String currentImageUrl = widget.imageUrls[_currentPage];
    print("Saving image: $currentImageUrl");

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Chức năng lưu về máy đang được phát triển."))
    );
  }

  //  HÀM HIỂN THỊ TÙY CHỌN (ĐỒNG BỘ THEME) 
  void _showOptionsSheet() {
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
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16.0),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(bottom: 8.0),
                decoration: BoxDecoration(
                  color: itemBackgroundColor,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: ListTile(
                  leading: Icon(Icons.download_outlined, color: iconColor),
                  title: Text(
                      "Lưu về máy",
                      style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600
                      )
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  onTap: _saveImageToGallery,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleZoomControls() {
    setState(() {
      _isZoomControlsVisible = !_isZoomControlsVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Logic ẩn/hiện nút (Giới hạn 500%)
    final bool canZoomIn = _currentScale < 4.9;
    final bool isZoomedIn = _currentScale > 1.01;

    final ScrollPhysics pageViewPhysics = isZoomedIn
        ? const NeverScrollableScrollPhysics()
        : const PageScrollPhysics();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. PageView
          GestureDetector(
            onTap: () {
              if (_isZoomControlsVisible) {
                _toggleZoomControls();
              }
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.imageUrls.length,
              physics: pageViewPhysics,
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1.0,
                  maxScale: 8.0, // Giới hạn 800%
                  onInteractionEnd: (details) {
                    setState(() {
                      _currentScale = _transformationController.value.getMaxScaleOnAxis();
                    });
                  },
                 child: SizedBox.expand(
                    child: Image.network(
                      widget.imageUrls[index],
                      fit: BoxFit.contain, // Đảm bảo ảnh luôn hiển thị trọn vẹn ban đầu
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Center(child: CircularProgressIndicator(color: Colors.white));
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Center(child: Icon(Icons.broken_image, color: Colors.white, size: 50));
                      },
                    ),
                  ),
                );
              },
              onPageChanged: (int page) {
                setState(() {
                  _currentPage = page;
                  _resetZoom();
                });
              },
            ),
          ),

          // 2. Lớp phủ Giao diện
          SafeArea(
            child: Stack(
              children: [
                // Nút Quay lại (Top-Left)
                Positioned(
                  top: 10.0,
                  left: 16.0,
                  child: _buildGlassButton(
                    icon: Icons.arrow_back,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // HIỂN THỊ % ZOOM VÀ NÚT 3 CHẤM (Top-Right)
                Positioned(
                  top: 10.0,
                  right: 16.0,
                  child: Row(
                    children: [
                      if (isZoomedIn)
                        _buildGlassText(
                          "${(_currentScale * 100).toStringAsFixed(0)}%",
                        ),

                      if (isZoomedIn)
                        const SizedBox(width: 8),

                      _buildGlassButton(
                        icon: Icons.more_vert,
                        onPressed: _showOptionsSheet,
                      ),
                    ],
                  ),
                ),

                // Chỉ báo (Indicator "1/3")
                if (widget.imageUrls.length > 1 && !_isZoomControlsVisible)
                  Positioned(
                    bottom: 80.0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _buildGlassText(
                        "${_currentPage + 1}/${widget.imageUrls.length}",
                      ),
                    ),
                  ),

                // ZOOM CONTROLS
                Positioned(
                  bottom: 10.0,
                  left: 0,
                  right: 0,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (Widget child, Animation<double> animation) {
                      return ScaleTransition(scale: animation, child: child);
                    },
                    child: _isZoomControlsVisible
                        ? Center(
                      key: const ValueKey('fullControls'),
                      child: _buildGlassZoomControls(canZoomIn, isZoomedIn),
                    )
                        : Align(
                      key: const ValueKey('singleButton'),
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16.0),
                        child: _buildGlassButton(
                          icon: Icons.zoom_in,
                          onPressed: _toggleZoomControls,
                        ),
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

  //  WIDGET HELPER 
  Widget _buildGlassZoomControls(bool canZoomIn, bool isZoomedIn) {
    final Color glassBarBorderColor = Colors.white.withOpacity(0.3);
    final Color glassBarBackgroundColor = Colors.white.withOpacity(0.15);

    return ClipRRect(
      borderRadius: BorderRadius.circular(30.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          height: 60,
          width: 260,
          decoration: BoxDecoration(
            color: glassBarBackgroundColor,
            borderRadius: BorderRadius.circular(30.0),
            border: Border.all(color: glassBarBorderColor, width: 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: Icon(Icons.zoom_in),
                iconSize: _iconSize,
                color: canZoomIn ? Colors.white : Colors.grey[700],
                onPressed: canZoomIn ? _zoomIn : null,
              ),
              IconButton(
                icon: Icon(Icons.restart_alt),
                iconSize: _iconSize,
                color: isZoomedIn ? Colors.white : Colors.grey[700],
                onPressed: isZoomedIn ? _resetZoom : null,
              ),
              IconButton(
                icon: Icon(Icons.zoom_out),
                iconSize: _iconSize,
                color: isZoomedIn ? Colors.white : Colors.grey[700],
                onPressed: isZoomedIn ? _zoomOut : null,
              ),
              IconButton(
                icon: Icon(Icons.close),
                iconSize: _iconSize,
                color: Colors.white,
                onPressed: _toggleZoomControls,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassButton({required IconData icon, required VoidCallback? onPressed}) {
    final Color glassBarBorderColor = Colors.white.withOpacity(0.3);
    final Color glassBarBackgroundColor = Colors.black.withOpacity(0.3);

    return ClipRRect(
      borderRadius: BorderRadius.circular(30.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: glassBarBackgroundColor,
            shape: BoxShape.circle,
            border: Border.all(color: glassBarBorderColor, width: 1.0),
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white),
            iconSize: 24.0,
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }

  Widget _buildGlassText(String text) {
    final Color glassBarBorderColor = Colors.white.withOpacity(0.3);
    final Color glassBarBackgroundColor = Colors.black.withOpacity(0.6);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20.0),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
          decoration: BoxDecoration(
            color: glassBarBackgroundColor,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: glassBarBorderColor, width: 1.0),
          ),
          child: Text(
            text,
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}