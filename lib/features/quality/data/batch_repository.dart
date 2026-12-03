import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_response.dart';
import 'models/batch_details_model.dart';
import '../../inspection/data/inspection_model.dart';

class BatchRepository {
  BatchRepository(this._api);
  final ApiClient _api;

  Future<BatchDetailsModel> getDetails(String batchId) async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      return BatchDetailsModel(
          batchId: batchId,
          productType: 'potato',
          totalQuantityKg: 5000,
          actualWasteKg: 80,
          totalInspectedCount: 100,
          reviewedCount: 15,
          humanRejectedCount: 5,
          status: 'active',
          samples: [
            InspectionModel(
                id: 'FG-1047',
                status: 'completed',
                productType: 'potato',
                batchId: batchId,
                predictedClass: 'fresh_healthy',
                confidence: .965,
                createdAt: DateTime.now().subtract(const Duration(hours: 1))),
            InspectionModel(
                id: 'FG-1046',
                status: 'completed',
                productType: 'potato',
                batchId: batchId,
                predictedClass: 'suspected_spoilage',
                confidence: .624,
                reviewRequired: true,
                reviewStatus: 'pending_review',
                createdAt: DateTime.now().subtract(const Duration(hours: 3))),
          ]);
    }
    // Backend v1.0 exposes the *current* batch only (supervisor/current-batch);
    // there is no batch-by-id API yet, so this flow stays gated with an honest
    // message. When a batch-detail endpoint ships, update ApiEndpoints.
    if (!AppConfig.supportsBatchDetails) {
      throw StateError(
        'تفاصيل الدفعة بالمعرف غير متاحة في الخادم الحالي '
        '(Backend v1.0 يوفر الدفعة الحالية فقط عبر شاشة المشرف).',
      );
    }
    final response = await _api.dio.get(ApiEndpoints.batchDetails(batchId));
    return BatchDetailsModel.fromJson(ApiEnvelope.dataMap(response.data));
  }
}
