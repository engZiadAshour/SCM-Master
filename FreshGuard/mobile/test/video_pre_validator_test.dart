import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/core/utils/video_pre_validator.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('freshguard_video_test');
  });

  tearDown(() async {
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  File file(String name) => File('${tempDir.path}/$name');

  group('VideoPreValidator', () {
    test('rejects a missing video file', () async {
      final result = await VideoPreValidator.validate(file('missing.mp4'));
      expect(result.isValid, isFalse);
      expect(result.message, isNotNull);
    });

    test('rejects an incomplete (too small) video file', () async {
      final target = file('tiny.mp4');
      await target.writeAsBytes(List.filled(1024, 0));
      final result = await VideoPreValidator.validate(target);
      expect(result.isValid, isFalse);
    });

    test('accepts supported backend video formats', () async {
      for (final extension in ['mp4', 'mov', 'avi', 'mkv']) {
        final target = file('clip.$extension');
        await target.writeAsBytes(List.filled(20 * 1024, 0));
        final result = await VideoPreValidator.validate(target);
        expect(result.isValid, isTrue, reason: extension);
      }
    });

    test('rejects formats not accepted by the AI service', () async {
      final target = file('clip.webm');
      await target.writeAsBytes(List.filled(20 * 1024, 0));
      final result = await VideoPreValidator.validate(target);
      expect(result.isValid, isFalse);
      expect(result.message, isNotNull);
    });

    test('accepts a supported mp4 within the size limits', () async {
      final target = file('sample.mp4');
      await target.writeAsBytes(List.filled(64 * 1024, 0));
      final result = await VideoPreValidator.validate(target);
      expect(result.isValid, isTrue);
      expect(result.message, isNull);
    });

    test('rejects a camera recording format unsupported by the AI service',
        () async {
      final target = file('live-recording.3gp');
      await target.writeAsBytes(List.filled(64 * 1024, 0));
      final result = await VideoPreValidator.validate(target);
      expect(result.isValid, isFalse);
    });
  });
}
