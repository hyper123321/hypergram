// user/models/save_account_model.dart

class SaveAccountModel {
  String? username;
  String? avatarUrl;
  bool isLoading;

  SaveAccountModel({
    this.username,
    this.avatarUrl,
    this.isLoading = true,
  });
}