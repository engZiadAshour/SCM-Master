import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/features/auth/data/auth_session.dart';
import 'package:freshguard_ai/features/inspection/data/inspection_model.dart';

void main() {
  group('AuthSession', () {
    test('parses the agreed API envelope and normalizes inspector role', () {
      final session = AuthSession.fromApi({
        'status': 'success',
        'data': {
          'token': 'jwt-test',
          'user': {
            'id': 'USR-101',
            'full_name': 'أحمد محمد',
            'role': 'quality_inspector',
            'facility': 'منشأة النيل',
          },
        },
      });
      expect(session.token, 'jwt-test');
      expect(session.role, 'Inspector');
      expect(session.fullName, 'أحمد محمد');
      expect(session.facility, 'منشأة النيل');
    });
  });

  group('InspectionModel', () {
    test('parses a completed inspection without treating confidence as safety',
        () {
      final inspection = InspectionModel.fromApi({
        'inspection_id': 'FG-1048',
        'status': 'completed',
        'product_type': 'potato',
        'confidence': 0.965,
        'review_required': false,
        'review_status': 'not_required',
      });
      expect(inspection.id, 'FG-1048');
      expect(inspection.confidence, 0.965);
      expect(inspection.reviewRequired, isFalse);
      expect(inspection.reviewStatus, 'not_required');
    });

    test('parses a Backend v1.0 defective row with verdict normalization', () {
      // Row shape from GET /api/supervisor/inspections.
      final inspection = InspectionModel.fromApi({
        'id': 51,
        'batch_id': 1,
        'product_type': 'orange',
        'status': 'defective',
        'confidence': 0.94,
        'defect_type': 'cankered',
        'line_id': 1,
        'image_path': '/uploads/uuid.jpg',
        'captured_at': '2026-11-28T18:30:00Z',
        'size_category': 'large',
        'needs_review': true,
        'model_version': 'ai-v1',
      });
      expect(inspection.id, '51');
      expect(inspection.rawStatus, 'defective');
      expect(inspection.status, 'completed'); // terminal verdict normalizes
      expect(inspection.predictedClass, 'suspected_spoilage');
      expect(inspection.defectType, 'cankered');
      expect(inspection.sizeCategory, 'large');
      expect(inspection.modelVersion, 'ai-v1');
      expect(inspection.lineId, 1);
      expect(inspection.reviewRequired, isTrue);
      expect(inspection.reviewStatus, 'pending_review');
      expect(inspection.createdAt, isNotNull);
    });

    test('normalizes a v1.0 good verdict and integer needs_review', () {
      final inspection = InspectionModel.fromApi({
        'id': 52,
        'product_type': 'potato',
        'status': 'good',
        'confidence': 0.99,
        'needs_review': 1,
        'captured_at': '2026-11-28T18:30:00Z',
      });
      expect(inspection.rawStatus, 'good');
      expect(inspection.status, 'completed');
      expect(inspection.predictedClass, 'fresh_healthy');
      expect(inspection.reviewRequired, isTrue);
    });
  });
}
