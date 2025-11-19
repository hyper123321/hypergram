// add_location_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/applocalizations.dart';

import '/post/controllers/add_location_controller.dart';
// import 'add_location_model.dart';

class AddLocationPage extends StatelessWidget {
  const AddLocationPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AddLocationController(),
      child: const _AddLocationView(),
    );
  }
}

class _AddLocationView extends StatelessWidget {
  const _AddLocationView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AddLocationController>();
    final controllerRead = context.read<AddLocationController>();

    // final localizations = AppLocalizations.of(context); // Dùng khi có key dịch
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
            "Thêm vị trí", // TODO: Dịch 'addLocation'
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 1.0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // 1. Ô tìm kiếm
          TextField(
            controller: controller.searchController,
            onChanged: controllerRead.onSearchChanged,
            decoration: InputDecoration(
              hintText: "Tìm kiếm vị trí...", // TODO: Dịch
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: itemBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30.0),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (value) {
              controllerRead.selectLocation(context, value);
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
              title: const Text(
                  "Sử dụng vị trí hiện tại", // TODO: Dịch
                  style: TextStyle(fontWeight: FontWeight.w500)
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              onTap: () {
                controllerRead.selectCurrentLocation(context);
              },
            ),
          ),

          // 3. (Optional) Kết quả tìm kiếm
          // Bạn có thể thêm ListView hiển thị danh sách gợi ý ở đây
          // dựa trên controller.model.searchResults
        ],
      ),
    );
  }
}