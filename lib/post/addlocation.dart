import 'package:flutter/material.dart';
import '/services/localization/applocalizations.dart';

class AddLocationPage extends StatefulWidget {
  const AddLocationPage({Key? key}) : super(key: key);

  @override
  State<AddLocationPage> createState() => _AddLocationPageState();
}

class _AddLocationPageState extends State<AddLocationPage> {
  final _searchController = TextEditingController();

  void _selectLocation(String locationName) {
    // Trả về tên vị trí đã chọn
    Navigator.pop(context, locationName);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode ? Colors.white.withOpacity(0.95) : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Thêm vị trí", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Ô tìm kiếm
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: "Tìm kiếm vị trí...",
              prefixIcon: Icon(Icons.search),
              filled: true,
              fillColor: itemBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30.0),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (value) {
              // TODO: Xử lý tìm kiếm vị trí
              _selectLocation(value); // Tạm thời trả về kết quả tìm kiếm
            },
          ),
          const SizedBox(height: 16.0),

          // 2. Nút chọn vị trí hiện tại
          Container(
            decoration: BoxDecoration(
              color: itemBackgroundColor,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: ListTile(
              leading: Icon(Icons.my_location, color: Theme.of(context).colorScheme.primary),
              title: Text("Sử dụng vị trí hiện tại", style: TextStyle(fontWeight: FontWeight.w500)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              onTap: () {
                _selectLocation("Vị trí Hiện tại");
              },
            ),
          ),
          // (Phần hiển thị kết quả tìm kiếm sẽ ở đây)
        ],
      ),
    );
  }
}