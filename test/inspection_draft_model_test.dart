import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/features/inspection/data/models/inspection_draft_model.dart';

void main() {
  test('offline draft round-trips through SQLite map representation', () {
    final original = InspectionDraftModel(
        localId: 'local-1',
        localImagePath: '/tmp/photo.jpg',
        batchId: 'B-1',
        productType: 'potato',
        capturedAt: DateTime.utc(2026, 10, 31),
        lastError: 'offline',
        attemptCount: 2);
    final restored = InspectionDraftModel.fromMap(original.toMap());
    expect(restored.localId, original.localId);
    expect(restored.localImagePath, original.localImagePath);
    expect(restored.batchId, original.batchId);
    expect(restored.capturedAt, original.capturedAt);
    expect(restored.attemptCount, 2);
    expect(restored.lastError, 'offline');
  });
}
