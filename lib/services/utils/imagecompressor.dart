import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ImageCompressor {
  // Đặt kích thước file tối đa (1MB = 1024 * 1024 bytes)
  static const int maxFileSizeInBytes = 1048576;

  /// Nén một file ảnh (File) để đảm bảo nó dưới 1MB.
  static Future<File?> compressImage(File file) async {
    try {
      // 1. Tạo đường dẫn file tạm thời
      final tempDir = await getTemporaryDirectory();
      // Luôn nén về .jpg để kiểm soát chất lượng
      final targetFileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final targetPath = p.join(tempDir.path, targetFileName);

      int quality = 85; // Bắt đầu ở chất lượng 85%
      XFile? compressedXFile;

      // 2. Nén lần đầu
      compressedXFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: quality,
        format: CompressFormat.jpeg, // Luôn nén về JPEG
      );

      if (compressedXFile == null) {
        print("Nén thất bại lần đầu.");
        return null; // Trả về null nếu nén thất bại
      }

      File compressedFile = File(compressedXFile.path);
      int fileSize = await compressedFile.length();

      // 3. Vòng lặp: Nếu file vẫn > 1MB VÀ chất lượng vẫn > 10%
      while (fileSize > maxFileSizeInBytes && quality > 10) {
        print("File vẫn quá lớn ($fileSize bytes). Giảm chất lượng...");
        quality -= 10; // Giảm 10% chất lượng

        // Nén lại TỪ FILE GỐC (để tránh nén chồng)
        compressedXFile = await FlutterImageCompress.compressAndGetFile(
          file.absolute.path,
          targetPath, // Ghi đè file nén tạm cũ
          quality: quality,
          format: CompressFormat.jpeg,
        );

        if (compressedXFile == null) {
          print("Nén thất bại ở vòng lặp.");
          return null;
        }

        compressedFile = File(compressedXFile.path);
        fileSize = await compressedFile.length();
      }

      // 4. Nếu chất lượng < 10% mà vẫn lớn hơn 1MB, trả về lỗi
      if (fileSize > maxFileSizeInBytes) {
        print("Không thể nén ảnh dưới 1MB.");
        return null; // (Hoặc bạn có thể trả về file đã nén dù nó > 1MB)
      }

      print("Nén hoàn tất: ${compressedFile.path}, size: $fileSize bytes");
      return compressedFile;

    } catch (e) {
      print("Lỗi nghiêm trọng khi nén ảnh: $e");
      return file; // Nếu lỗi, trả về file gốc (không an toàn)
    }
  }
}