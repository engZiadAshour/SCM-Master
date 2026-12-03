import 'dart:io';

class VideoValidationResult {
  const VideoValidationResult(this.isValid, this.message);

  final bool isValid;
  final String? message;

  const VideoValidationResult.valid() : this(true, null);
  const VideoValidationResult.invalid(String message) : this(false, message);
}

/// On-device pre-checks for inspection videos before any preview or future
/// upload. Mirrors [ImagePreValidator] so both media kinds behave the same.
/// Validation runs locally only — no file is sent anywhere.
class VideoPreValidator {
  VideoPreValidator._();

  static const int maxBytes = 50 * 1024 * 1024; // 50 MB
  static const int minBytes = 10 * 1024; // 10 KB
  static const Set<String> allowedExtensions = {
    'mp4',
    'mov',
    'webm',
    'm4v',
    '3gp',
  };

  static Future<VideoValidationResult> validate(File file) async {
    try {
      if (!await file.exists()) {
        return const VideoValidationResult.invalid(
          'ملف الفيديو غير موجود. أعد اختيار الفيديو.',
        );
      }
      final length = await file.length();
      if (length < minBytes) {
        return const VideoValidationResult.invalid(
          'الفيديو صغير جدًا أو غير مكتمل.',
        );
      }
      if (length > maxBytes) {
        return const VideoValidationResult.invalid(
          'حجم الفيديو أكبر من 50 ميجابايت. اختر فيديو أصغر.',
        );
      }
      final extension = file.path.split('.').last.toLowerCase();
      if (!allowedExtensions.contains(extension)) {
        return const VideoValidationResult.invalid(
          'صيغة الفيديو غير مدعومة. استخدم MP4 أو MOV أو WEBM.',
        );
      }
      return const VideoValidationResult.valid();
    } on FileSystemException {
      return const VideoValidationResult.invalid(
        'تعذر قراءة الفيديو من الجهاز.',
      );
    } catch (_) {
      return const VideoValidationResult.invalid(
        'حدث خطأ أثناء التحقق من الفيديو.',
      );
    }
  }
}
