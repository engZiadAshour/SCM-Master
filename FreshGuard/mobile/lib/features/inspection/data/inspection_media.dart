import 'dart:io';

/// Kind of media attached to an inspection. Image inspection is the
/// established backend-integrated flow; video modes are prepared on-device
/// until a video-analysis endpoint is approved by the backend team.
enum InspectionMediaKind { image, video }

/// Lightweight descriptor of a locally selected or recorded media file.
/// It deliberately carries no AI result fields: video analysis is not
/// available yet, and the app must never fabricate one.
class InspectionMediaInfo {
  const InspectionMediaInfo({
    required this.path,
    required this.kind,
    this.sizeBytes,
    this.duration,
  });

  final String path;
  final InspectionMediaKind kind;
  final int? sizeBytes;
  final Duration? duration;

  String get fileName {
    final name = path.split(Platform.pathSeparator).last;
    return name.split('/').last;
  }

  String get sizeLabel {
    final bytes = sizeBytes;
    if (bytes == null || bytes <= 0) return '—';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get durationLabel {
    final value = duration;
    if (value == null) return '—';
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
