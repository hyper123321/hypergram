// add_location_controller.dart
import 'package:flutter/material.dart';
import '/post/models/add_location_model.dart';

class AddLocationController with ChangeNotifier {
  // 1. STATE
  final AddLocationModel _model = AddLocationModel();
  final searchController = TextEditingController();

  // 2. GETTERS
  AddLocationModel get model => _model;

  // 3. LOGIC NGHIỆP VỤ

  // Khi người dùng nhấn Enter trên bàn phím hoặc chọn kết quả tìm kiếm
  void selectLocation(BuildContext context, String locationName) {
    if (locationName.trim().isNotEmpty) {
      Navigator.pop(context, locationName);
    }
  }

  // Khi người dùng chọn "Vị trí hiện tại"
  void selectCurrentLocation(BuildContext context) {
    // TODO: Sau này tích hợp Geolocator để lấy vị trí thật
    // Hiện tại trả về chuỗi fix cứng
    Navigator.pop(context, "Vị trí Hiện tại");
  }

  // Xử lý khi text thay đổi (nếu cần search realtime)
  void onSearchChanged(String value) {
    _model.searchQuery = value;
    notifyListeners();
    // TODO: Gọi API search location tại đây
  }

  // 4. DISPOSE
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}