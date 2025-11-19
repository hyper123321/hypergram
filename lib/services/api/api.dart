import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CloudinaryApi {

  // --- 1. GIỮ NGUYÊN CÁC GIÁ TRỊ CỦA BẠN ---
  static String _defaultCloudName = "dhldfvbe6";
  static String _defaultUploadPreset = "images"; // (Bạn tự điền preset)

  static String get defaultCloudName => _defaultCloudName;
  static String get defaultUploadPreset => _defaultUploadPreset;
  static set defaultCloudName(String newName) {
    _defaultCloudName = newName;
  }
  static set defaultUploadPreset(String newPreset) {
    _defaultUploadPreset = newPreset;
  }

  // --- 2. HÀM TẢI ẢNH (GIỮ NGUYÊN) ---
  static Future<String?> uploadImage({
    required File imageFile,
    String? cloudName,
    String? uploadPreset,
  }) async {

    final String finalCloudName = cloudName ?? _defaultCloudName;
    final String finalUploadPreset = uploadPreset ?? _defaultUploadPreset;

    final url = Uri.parse("https://api.cloudinary.com/v1_1/$finalCloudName/image/upload");

    try {
      final request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = finalUploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();

      if (response.statusCode == 200) {
        final responseData = await response.stream.bytesToString();
        final jsonResponse = json.decode(responseData);
        return jsonResponse['secure_url'];
      } else {
        print("Lỗi tải ảnh Cloudinary: ${response.statusCode}");
        final responseData = await response.stream.bytesToString();
        print(responseData);
        return null;
      }
    } catch (e) {
      print("Lỗi tải ảnh Cloudinary (Exception): $e");
      return null;
    }
  }

  // --- 3. HÀM MỚI (HÀM BỊ THIẾU GÂY LỖI) ---
  /// Tạo URL ảnh thu nhỏ (thumbnail) từ URL Cloudinary
  static String getThumbnail(String originalUrl, {int width = 100, int height = 100}) {
    if (originalUrl.isEmpty || !originalUrl.contains('cloudinary.com/v1_1')) {
      return originalUrl; // Trả về gốc nếu không phải link Cloudinary
    }

    // Tách URL ở chữ 'upload/'
    var parts = originalUrl.split('upload/');
    if (parts.length != 2) return originalUrl; // Không đúng định dạng

    // Thêm các tham số thay đổi kích thước
    // w_100,h_100,c_fill (width 100, height 100, crop (c) fill (lấp đầy))
    // f_auto (format tự động), q_auto (chất lượng tự động)
    String transformations = 'w_$width,h_$height,c_fill,f_auto,q_auto/';

    // Ghép lại: "https://.../upload/w_100,h_100,c_fill,f_auto,q_auto/v12345/image.jpg"
    return "${parts[0]}upload/$transformations${parts[1]}";
  }
}