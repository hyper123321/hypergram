// media_view_controller.dart
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import '/services/utils/toastutil.dart';
import '/post/models/media_view_model.dart';

class MediaViewController with ChangeNotifier {
  late MediaViewModel _model;

  // Controllers của Flutter
  late PageController pageController;
  late TransformationController transformationController;

  // Getters
  MediaViewModel get model => _model;

  // 1. KHỞI TẠO
  void init(List<String> imageUrls, int initialIndex) {
    _model = MediaViewModel(
      imageUrls: imageUrls,
      currentPage: initialIndex,
    );

    pageController = PageController(initialPage: initialIndex);
    transformationController = TransformationController();

    // Lắng nghe sự thay đổi scale từ thao tác tay (pinch)
    transformationController.addListener(_onTransformationChanged);
  }

  void _onTransformationChanged() {
    final newScale = transformationController.value.getMaxScaleOnAxis();
    if (_model.currentScale != newScale) {
      _model.currentScale = newScale;
      notifyListeners();
    }
  }

  // Cập nhật scale khi zoom tay xong
  void onInteractionEnd(ScaleEndDetails details) {
    _model.currentScale = transformationController.value.getMaxScaleOnAxis();
    notifyListeners();
  }

  // 2. LOGIC CHUYỂN TRANG
  void onPageChanged(int page) {
    _model.currentPage = page;
    resetZoom(); // Reset zoom khi sang trang mới
    notifyListeners();
  }

  // 3. LOGIC ZOOM THỦ CÔNG
  void zoomIn(BuildContext context) {
    double newScale = _model.currentScale * 1.5;
    if (newScale > 8.0) newScale = 8.0;
    _setZoom(context, newScale);
  }

  void zoomOut(BuildContext context) {
    double newScale = _model.currentScale / 1.5;
    if (newScale < 1.0) newScale = 1.0;
    _setZoom(context, newScale);
  }

  void resetZoom() {
    transformationController.value = Matrix4.identity();
    _model.currentScale = 1.0;
    notifyListeners();
  }

  void _setZoom(BuildContext context, double scale) {
    final Size screenSize = MediaQuery.of(context).size;
    final double screenWidth = screenSize.width;
    final double screenHeight = screenSize.height;

    // Tính toán ma trận để zoom từ tâm màn hình
    final matrix = Matrix4.identity()
      ..translate(screenWidth / 2, screenHeight / 2)
      ..scale(scale)
      ..translate(-screenWidth / 2, -screenHeight / 2);

    transformationController.value = matrix;
    _model.currentScale = scale;
    notifyListeners();
  }

  // 4. LOGIC UI KHÁC
  void toggleZoomControls() {
    _model.isZoomControlsVisible = !_model.isZoomControlsVisible;
    notifyListeners();
  }

  // 5. LOGIC LƯU ẢNH (Đã tích hợp logic thật)
  Future<void> saveImageToGallery(BuildContext context) async {
    // Đóng BottomSheet
    Navigator.pop(context);

    final String currentImageUrl = _model.currentImageUrl;

    // Check quyền (Tương tự PostFunctions)
    var photoStatus = await Permission.photos.request();
    var storageStatus = await Permission.storage.request();

    if (!photoStatus.isGranted && !storageStatus.isGranted) {
      // Thử check manageExternalStorage cho Android mới nếu cần
      var manageStatus = await Permission.manageExternalStorage.status;
      if (!manageStatus.isGranted) {
        ToastUtil.showErrorToast("Cần cấp quyền để lưu ảnh.");
        return;
      }
    }

    ToastUtil.showToast("Đang lưu ảnh...");

    try {
      final Dio dio = Dio();
      final tempDir = await getTemporaryDirectory();

      String fileName = currentImageUrl.split('/').last.split('?').first;
      if (!fileName.contains('.')) fileName = "$fileName.jpg";

      String savePath = "${tempDir.path}/$fileName";

      await dio.download(currentImageUrl, savePath);
      await Gal.putImage(savePath, album: null);

      ToastUtil.showToast("Đã lưu ảnh vào thư viện.");
    } catch (e) {
      print("Lỗi lưu ảnh: $e");
      ToastUtil.showErrorToast("Lỗi khi lưu ảnh.");
    }
  }

  @override
  void dispose() {
    pageController.dispose();
    transformationController.dispose();
    super.dispose();
  }
}