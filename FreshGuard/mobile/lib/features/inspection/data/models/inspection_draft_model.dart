class InspectionDraftModel {
  const InspectionDraftModel({
    required this.localId,
    required this.localImagePath,
    required this.batchId,
    required this.productType,
    required this.capturedAt,
    this.lastError,
    this.attemptCount = 0,
  });

  final String localId;
  final String localImagePath;
  final String batchId;
  final String productType;
  final DateTime capturedAt;
  final String? lastError;
  final int attemptCount;

  Map<String, Object?> toMap() => {
        'local_id': localId,
        'image_path': localImagePath,
        'batch_id': batchId,
        'product_type': productType,
        'captured_at': capturedAt.toIso8601String(),
        'last_error': lastError,
        'attempt_count': attemptCount,
      };

  factory InspectionDraftModel.fromMap(Map<String, Object?> map) =>
      InspectionDraftModel(
        localId: map['local_id'] as String,
        localImagePath: map['image_path'] as String,
        batchId: map['batch_id'] as String,
        productType: map['product_type'] as String,
        capturedAt: DateTime.parse(map['captured_at'] as String),
        lastError: map['last_error'] as String?,
        attemptCount: (map['attempt_count'] as int?) ?? 0,
      );
}
