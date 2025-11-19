// media_view_model.dart
import 'package:flutter/material.dart';

class MediaViewModel {
  final List<String> imageUrls;
  int currentPage;

  // State Zoom
  double currentScale = 1.0;

  // State UI
  bool isZoomControlsVisible = false;

  MediaViewModel({
    required this.imageUrls,
    required this.currentPage,
  });

  String get currentImageUrl => imageUrls[currentPage];

  bool get isZoomedIn => currentScale > 1.01;
  bool get canZoomIn => currentScale < 4.9;

  String get progressText => "${currentPage + 1}/${imageUrls.length}";
  String get zoomPercentText => "${(currentScale * 100).toStringAsFixed(0)}%";
}