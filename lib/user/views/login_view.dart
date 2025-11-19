// login_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/services/localization/stringextensions.dart';
import '/user/controllers/login_controller.dart'; // Import controller
import '/user/models/login_model.dart'; // Import model

// Widget này cung cấp Controller cho cây widget con
class Login extends StatelessWidget {
  const Login({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginController(),
      child: const _LoginView(),
    );
  }
}

// Chuyển sang StatefulWidget để gọi init() trong initState
class _LoginView extends StatefulWidget {
  const _LoginView({Key? key}) : super(key: key);

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  @override
  void initState() {
    super.initState();
    // Khởi tạo controller, tải tài khoản đã lưu
    context.read<LoginController>().init();
  }

  @override
  Widget build(BuildContext context) {
    // Dùng Consumer để lắng nghe thay đổi và build lại UI
    return Consumer<LoginController>(
      builder: (context, controller, child) {

        // --- LOGIC CHỌN GIAO DIỆN ---
        Widget currentView;
        if (controller.isLoading) {
          currentView = const Center(child: CircularProgressIndicator());
        } else if (controller.selectedAccount != null) {
          currentView = _buildPasswordOnlyView(context, controller, controller.selectedAccount!);
        } else if (controller.showEmailForm) {
          currentView = _buildEmailPasswordView(context, controller);
        } else {
          currentView = _buildAccountListView(context, controller);
        }
        // --- KẾT THÚC LOGIC CHỌN GIAO DIỆN ---

        // Trả về Scaffold chứa giao diện đã chọn
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: _buildAppBar(context, controller),
          body: currentView,
        );
      },
    );
  }

  // --- APPBAR CHUNG ---
  AppBar _buildAppBar(BuildContext context, LoginController controller) {
    String title = 'login'.tr(context);
    bool showBackButton = Navigator.canPop(context);

    if (controller.selectedAccount != null) {
      showBackButton = true;
    }
    else if (controller.showEmailForm && controller.savedAccounts.isNotEmpty) {
      showBackButton = true;
    }

    return AppBar(
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18.0)),
      centerTitle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 1.0,
      leading: showBackButton
          ? IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () {
          if (controller.selectedAccount != null) {
            controller.goToList(); // Từ màn hình pass -> Về list
          } else if (controller.showEmailForm && controller.savedAccounts.isNotEmpty) {
            controller.goToList(); // Từ màn hình email -> Về list
          } else {
            Navigator.pop(context); // Mặc định: Pop route
          }
        },
      )
          : null,
      automaticallyImplyLeading: false,
    );
  }

  // --- GIAO DIỆN 1: ĐĂNG NHẬP EMAIL/PASSWORD (Giữ nguyên) ---
  Widget _buildEmailPasswordView(BuildContext context, LoginController controller) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;
    final String logoAssetPath = isLightMode
        ? 'lib/assets/images/hypergram_logo_dark.png'
        : 'lib/assets/images/hypergram_logo_light.png';

    final controllerRead = context.read<LoginController>();

    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        const SizedBox(height: 30),
        Center(
          child: Image.asset(
            logoAssetPath,
            height: 100,
            errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.image_not_supported_outlined),
          ),
        ),
        const SizedBox(height: 50),
        Form(
          key: controller.formKey,
          child: Column(
            children: [
              // Ô nhập Email
              TextFormField(
                controller: controller.emailController,
                decoration: InputDecoration(
                  labelText: 'email'.tr(context),
                  prefixIcon: const Icon(Icons.email_outlined),
                  filled: true,
                  fillColor: itemBackgroundColor,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide.none),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    controllerRead.validateEmail(context, value),
              ),
              const SizedBox(height: 16),
              // Ô nhập Mật khẩu
              TextFormField(
                controller: controller.passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'password'.tr(context),
                  prefixIcon: const Icon(Icons.lock_outline),
                  filled: true,
                  fillColor: itemBackgroundColor,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide.none),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                ),
                textInputAction: TextInputAction.done,
                onEditingComplete: controller.isLoading
                    ? null
                    : () => controllerRead.signIn(context),
                validator: (value) =>
                    controllerRead.validatePassword(context, value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // --- ROW CHỨA CHECKBOX VÀ NÚT QUÊN MẬT KHẨU ---
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Checkbox "Lưu thông tin"
            Expanded(
              child: CheckboxListTile(
                title: Text("Lưu thông tin"), // TODO: Dịch
                value: controller.rememberMe,
                onChanged: (bool? newValue) {
                  controllerRead.onSaveInfoTapped(context, newValue);
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: colorScheme.primary,
              ),
            ),
            // Nút "Quên mật khẩu"
            TextButton(
              onPressed: controller.isLoading
                  ? null
                  : () {
                controllerRead.navigateToForgetPassword(context);
              },
              child: Text('forgotPassword'.tr(context)),
            ),
          ],
        ),

        const SizedBox(height: 24),
        // Nút Đăng nhập
        ElevatedButton(
          onPressed: controller.isLoading
              ? null
              : () => controllerRead.signIn(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            textStyle:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          child: controller.isLoading
              ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2))
              : Text('login'.tr(context)),
        ),
        const SizedBox(height: 32),

        // Link "Chưa có tài khoản?" (Giữ nguyên như gốc)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('noAccount'.tr(context)),
            TextButton(
              onPressed: controller.isLoading
                  ? null
                  : () => controllerRead.navigateToRegister(context),
              child: Text('register'.tr(context),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ],
    );
  }

  // --- GIAO DIỆN 2: DANH SÁCH TÀI KHOẢN (Giữ nguyên theo yêu cầu) ---
  Widget _buildAccountListView(BuildContext context, LoginController controller) {
    final controllerRead = context.read<LoginController>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          // Danh sách tài khoản
          Expanded(
            child: ListView.builder(
              itemCount: controller.savedAccounts.length,
              itemBuilder: (context, index) {
                final account = controller.savedAccounts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    onTap: () => controllerRead.selectAccount(account),
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundImage: (account.avatarUrl != null
                          ? NetworkImage(account.avatarUrl!)
                          : null)
                      as ImageProvider?,
                      child: (account.avatarUrl == null)
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    title: Text(
                      account.username ?? 'Unnamed User', // Lỗi "Unnamed User" ở đây
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(account.email),
                    trailing: IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {
                        // Hiển thị menu xóa
                        showModalBottomSheet(
                          context: context,
                          builder: (sheetContext) => Wrap(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                title: const Text('Xóa tài khoản này', // TODO: Dịch
                                    style: TextStyle(color: Colors.redAccent)),
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                  controllerRead.deleteSavedAccount(account.uid);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),

          // --- PHẦN NÚT BẤM BÊN DƯỚI ---
          const Divider(height: 32),
          // Nút để đăng nhập tài khoản khác
          OutlinedButton(
            onPressed: controller.isLoading
                ? null
                : () => controllerRead.unselectAccount(),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: const Size(double.infinity, 44),
            ),
            child: const Text("Đăng nhập bằng tài khoản khác"), // TODO: Dịch
          ),
          const SizedBox(height: 16),

          // Nút Đăng ký (với chữ "Đăng ký tài khoản")
          OutlinedButton(
            onPressed: controller.isLoading
                ? null
                : () => controllerRead.navigateToRegister(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: const Size(double.infinity, 44),
            ),
            // TODO: Bạn cần thêm key 'registerAccount' vào file localization
            child: Text('registerAccount'.tr(context)),
          ),
        ],
      ),
    );
  }


  // --- GIAO DIỆN 3: CHỈ NHẬP MẬT KHẨU (ĐÃ XÓA CHECKBOX) ---
  Widget _buildPasswordOnlyView(BuildContext context, LoginController controller, SavedAccount account) {
    // (Lấy các biến UI)
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final Color itemBackgroundColor = isLightMode
        ? Colors.white.withOpacity(0.95)
        : Colors.white.withOpacity(0.05);
    final colorScheme = Theme.of(context).colorScheme;
    final controllerRead = context.read<LoginController>();

    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        const SizedBox(height: 30),
        // Hiển thị thông tin tài khoản
        CircleAvatar(
          radius: 40,
          backgroundImage: (account.avatarUrl != null
              ? NetworkImage(account.avatarUrl!)
              : null)
          as ImageProvider?,
          child: (account.avatarUrl == null)
              ? const Icon(Icons.person, size: 40)
              : null,
        ),
        const SizedBox(height: 12),
        Text(
          account.username ?? 'Unnamed User', // Lỗi "Unnamed User" ở đây
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          account.email,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 40),
        // Form chỉ có mật khẩu
        Form(
          key: controller.formKey,
          child: Column(
            children: [
              TextFormField(
                controller: controller.passwordController,
                obscureText: true,
                autofocus: true, // Tự động focus vào ô mật khẩu
                decoration: InputDecoration(
                  labelText: 'password'.tr(context),
                  prefixIcon: const Icon(Icons.lock_outline),
                  filled: true,
                  fillColor: itemBackgroundColor,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide.none),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
                ),
                textInputAction: TextInputAction.done,
                onEditingComplete: controller.isLoading
                    ? null
                    : () => controllerRead.signIn(context),
                validator: (value) =>
                    controllerRead.validatePassword(context, value),
              ),
            ],
          ),
        ),

        // --- CHECKBOX ĐÃ BỊ XÓA THEO YÊU CẦU ---
        const SizedBox(height: 32), // Tăng khoảng cách lên
        // --- KẾT THÚC SỬA ---

        // Nút Đăng nhập
        ElevatedButton(
          onPressed: controller.isLoading
              ? null
              : () => controllerRead.signIn(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            textStyle:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          child: controller.isLoading
              ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2))
              : Text('login'.tr(context)),
        ),
      ],
    );
  }
}