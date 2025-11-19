// main_nav_controller.dart
import 'package:flutter/material.dart';

class MainNavController with ChangeNotifier {
  // 1. Trạng thái (State)
  int _selectedIndex = 0;
  bool _reverse = false;
  double _currentPosition = 0.0;
  bool _isPressed = false;

  // 2. Animation
  late AnimationController _animationController;
  late Animation<double> _animation;

  // 3. Getters (để View đọc)
  int get selectedIndex => _selectedIndex;
  bool get reverse => _reverse;
  double get currentPosition => _currentPosition;
  bool get isPressed => _isPressed;

  // 4. Khởi tạo
  // View sẽ gọi hàm này và truyền 'vsync' (TickerProvider) vào
  void init(TickerProvider vsync) {
    _animationController = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 250),
    );

    _animation = Tween<double>(begin: 0.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    // Listener này cập nhật vị trí của "pill"
    _animationController.addListener(() {
      _currentPosition = _animation.value;
      notifyListeners(); // Thông báo cho View vẽ lại
    });
  }

  // 5. Logic xử lý sự kiện
  void onItemTapped(int index) {
    if (index != _selectedIndex) {
      _reverse = index < _selectedIndex;
      _selectedIndex = index;
      notifyListeners(); // Cập nhật trang và hướng
    }
    // Snap về vị trí
    _animateTo(index.toDouble());
  }

  void onPressDown() {
    _animationController.stop();
    _isPressed = true;
    notifyListeners(); // Phóng to "pill"
  }

  void onPressUp() {
    _isPressed = false;
    notifyListeners(); // Thu nhỏ "pill"
  }

  // Xử lý cử chỉ "Pan" (trượt)
  void onPanStart(DragStartDetails details) {
    onPressDown();
  }

  void onPanUpdate(DragUpdateDetails details, double tabWidth) {
    double delta = details.delta.dx / tabWidth;
    double newPosition = (_currentPosition + delta).clamp(0.0, 3.0); // 3.0 = 4 tab - 1
    int newIndex = newPosition.round();

    _currentPosition = newPosition;
    if (newIndex != _selectedIndex) {
      _reverse = newIndex < _selectedIndex;
      _selectedIndex = newIndex;
    }
    notifyListeners(); // Cập nhật liên tục
  }

  void onPanEnd(DragEndDetails details) {
    onPressUp();
    _animateTo(_selectedIndex.toDouble());
  }

  // 6. Logic nội bộ
  void _animateTo(double target) {
    _animation = Tween<double>(begin: _currentPosition, end: target).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));
    _animationController.forward(from: 0.0);
  }

  // 7. Hủy
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}