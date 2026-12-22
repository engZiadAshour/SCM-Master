import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/core/network/api_client.dart';
import 'package:freshguard_ai/features/quality/data/quality_review_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QualityReviewRepository demo workflow', () {
    late QualityReviewRepository repository;

    setUp(() {
      repository = QualityReviewRepository(ApiClient());
    });

    test('provides pending samples with explicit review requirement', () async {
      final pending = await repository.pendingReviews();
      expect(pending, isNotEmpty);
      expect(pending.every((item) => item.reviewRequired), isTrue);
      expect(pending.every((item) => item.reviewStatus == 'pending_review'),
          isTrue);
    });

    test('demo decision completes without pretending to record waste',
        () async {
      await repository.submitDecision(
        inspectionId: 'FG-1046',
        decision: 'rejected',
        notes: 'مرفوض بعد المراجعة البشرية',
      );
      // Waste is not part of a review decision response/model.
      expect(true, isTrue);
    });

    test('loads alerts with an inspection reference', () async {
      final alerts = await repository.alerts();
      expect(alerts, isNotEmpty);
      expect(alerts.every((alert) => alert.inspectionId.isNotEmpty), isTrue);
      expect(
          alerts.every((alert) =>
              {'info', 'warning', 'critical'}.contains(alert.severity)),
          isTrue);
    });
  });
}
