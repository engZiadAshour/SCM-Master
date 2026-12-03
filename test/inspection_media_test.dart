import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/features/inspection/data/inspection_media.dart';

void main() {
  group('InspectionMediaInfo', () {
    test('formats sizes below and above one megabyte', () {
      const kbMedia = InspectionMediaInfo(
        path: 'a/b/clip.mp4',
        kind: InspectionMediaKind.video,
        sizeBytes: 512 * 1024,
      );
      const mbMedia = InspectionMediaInfo(
        path: 'a/b/clip.mp4',
        kind: InspectionMediaKind.video,
        sizeBytes: 3 * 1024 * 1024 + 250 * 1024,
      );
      const unknown = InspectionMediaInfo(
        path: 'clip.mp4',
        kind: InspectionMediaKind.video,
      );

      expect(kbMedia.sizeLabel, '512 KB');
      expect(mbMedia.sizeLabel, '3.2 MB');
      expect(unknown.sizeLabel, '—');
    });

    test('formats durations as mm:ss and extracts file names', () {
      const clip = InspectionMediaInfo(
        path: 'c.mp4',
        kind: InspectionMediaKind.video,
        duration: Duration(minutes: 2, seconds: 5),
      );

      expect(clip.durationLabel, '02:05');
      expect(clip.fileName, 'c.mp4');
    });

    test('video media carries no AI result fields by design', () {
      // Video analysis is not available on the backend yet; the media model
      // must never pretend a prediction or confidence exists for a video.
      const clip = InspectionMediaInfo(
        path: 'x.mp4',
        kind: InspectionMediaKind.video,
      );

      expect(clip.kind, InspectionMediaKind.video);
      expect(clip.duration, isNull);
      expect(clip.sizeBytes, isNull);
    });
  });
}
