import 'dart:io';

class ImageValidationResult {
  const ImageValidationResult(this.isValid, this.message);

  final bool isValid;
  final String? message;

  const ImageValidationResult.valid() : this(true, null);
  const ImageValidationResult.invalid(String message) : this(false, message);
}

class ImagePreValidator {
  // Limits aligned with the Backend v1.0 ingest contract:
  // JPG/JPEG/PNG only, max 5 MB, min 10 KB.
  static const int maxBytes = 5 * 1024 * 1024; // 5 MB
  static const int minBytes = 10 * 1024; // 10 KB
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png'};

  static Future<ImageValidationResult> validate(File file) async {
    try {
      if (!await file.exists()) {
        return const ImageValidationResult.invalid(
          'ملف الصورة غير موجود. أعد اختيار الصورة.',
        );
      }
      final length = await file.length();
      if (length < minBytes) {
        return const ImageValidationResult.invalid(
          'الصورة صغيرة جدًا أو غير مكتملة.',
        );
      }
      if (length > maxBytes) {
        return const ImageValidationResult.invalid(
          'حجم الصورة أكبر من 5 ميجابايت (الحد المسموح في الخادم). اختر صورة أصغر.',
        );
      }
      final extension = file.path.split('.').last.toLowerCase();
      if (!allowedExtensions.contains(extension)) {
        return const ImageValidationResult.invalid(
          'صيغة الصورة غير مدعومة. استخدم JPG أو PNG.',
        );
      }
      return const ImageValidationResult.valid();
    } on FileSystemException {
      return const ImageValidationResult.invalid(
        'تعذر قراءة الصورة من الجهاز.',
      );
    } catch (_) {
      return const ImageValidationResult.invalid(
        'حدث خطأ أثناء التحقق من الصورة.',
      );
    }
  }
}
