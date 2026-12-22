import '../../../inspection/data/inspection_model.dart';

class BatchDetailsModel {
  const BatchDetailsModel(
      {required this.batchId,
      required this.productType,
      required this.totalQuantityKg,
      required this.actualWasteKg,
      required this.totalInspectedCount,
      required this.reviewedCount,
      required this.humanRejectedCount,
      required this.status,
      required this.samples});
  final String batchId, productType, status;
  final double totalQuantityKg, actualWasteKg;
  final int totalInspectedCount, reviewedCount, humanRejectedCount;
  final List<InspectionModel> samples;
  double get rejectionRate => totalInspectedCount == 0
      ? 0
      : humanRejectedCount / totalInspectedCount * 100;

  factory BatchDetailsModel.fromJson(Map<String, dynamic> json) {
    final samplesJson = json['samples'] as List? ?? const [];
    return BatchDetailsModel(
      batchId: '${json['batch_id'] ?? ''}',
      productType: '${json['product_type'] ?? 'potato'}',
      totalQuantityKg: (json['total_quantity_kg'] as num?)?.toDouble() ?? 0,
      actualWasteKg: (json['actual_waste_kg'] as num?)?.toDouble() ?? 0,
      totalInspectedCount:
          (json['total_inspected_count'] as num?)?.toInt() ?? 0,
      reviewedCount: (json['reviewed_count'] as num?)?.toInt() ?? 0,
      humanRejectedCount: (json['human_rejected_count'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'active'}',
      samples: samplesJson
          .map((e) =>
              InspectionModel.fromApi(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
    );
  }
}
