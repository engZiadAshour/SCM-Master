class InspectionModel {
  const InspectionModel({
    required this.id,
    required this.status,
    required this.productType,
    this.rawStatus = '',
    this.batchId,
    this.imageUrl,
    this.predictedClass,
    this.defectType,
    this.sizeCategory,
    this.modelVersion,
    this.lineId,
    this.confidence,
    this.reviewRequired = false,
    this.reviewStatus = 'not_required',
    this.humanDecision,
    this.createdAt,
  });

  final String id;

  /// Lifecycle status normalized for UI/polling logic across both contracts:
  /// `processing` / `completed` / `failed` / `queued_offline`. Terminal
  /// verdicts from Backend v1.0 (`good` / `defective`) normalize to
  /// `completed` because they arrive as final results.
  final String status;

  /// The server's own status value, untouched (`good`, `defective`,
  /// `completed`, `processing`, ...). Display and debugging use.
  final String rawStatus;

  final String productType;
  final String? batchId;
  final String? imageUrl;

  /// Model classification label. When Backend v1.0 sends only a verdict
  /// (`good` / `defective`), the verdict maps to the established display
  /// classes so existing screens render unchanged — documented normalization,
  /// not a fabricated extra field.
  final String? predictedClass;

  // Backend v1.0 fields (tolerant parsing — absent in the proposed contract).
  final String? defectType;
  final String? sizeCategory;
  final String? modelVersion;
  final int? lineId;

  final double? confidence;
  final bool reviewRequired;
  final String reviewStatus;
  final String? humanDecision;
  final DateTime? createdAt;

  factory InspectionModel.fromApi(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? '').toString();
    // needs_review arrives as JSON boolean in v1.0 reads and as true/false/1/0
    // in multipart ingest forms — accept every documented form.
    final needsReviewFlag = json['review_required'] ?? json['needs_review'];
    final needsReview = needsReviewFlag == true ||
        needsReviewFlag == 1 ||
        needsReviewFlag == '1';
    return InspectionModel(
      // `id` is the Backend's numeric primary key used by detail routes;
      // `inspection_id` is the stable external id used for MQTT deduplication.
      id: (json['id'] ?? json['inspection_id'] ?? '').toString(),
      status: _normalizeStatus(rawStatus),
      rawStatus: rawStatus,
      productType: (json['product_type'] ?? 'potato').toString(),
      batchId: json['batch_id']?.toString(),
      imageUrl: json['image_url']?.toString() ?? json['image']?.toString(),
      predictedClass:
          json['predicted_class']?.toString() ?? _classFromVerdict(rawStatus),
      defectType: json['defect_type']?.toString(),
      sizeCategory: json['size_category']?.toString(),
      modelVersion: json['model_version']?.toString(),
      lineId: json['line_id'] is num ? (json['line_id'] as num).toInt() : null,
      confidence: json['confidence'] is num
          ? (json['confidence'] as num).toDouble()
          : null,
      reviewRequired: needsReview,
      reviewStatus: json['review_status']?.toString() ??
          (needsReview ? 'pending_review' : 'not_required'),
      humanDecision: json['human_decision']?.toString(),
      createdAt: DateTime.tryParse(
        (json['created_at'] ?? json['captured_at'] ?? '').toString(),
      ),
    );
  }

  static String _normalizeStatus(String rawStatus) {
    final value = rawStatus.toLowerCase();
    if (value.isEmpty) return 'processing';
    return switch (value) {
      'good' || 'defective' || 'completed' => 'completed',
      'failed' => 'failed',
      'queued' => 'processing',
      _ => value,
    };
  }

  static String? _classFromVerdict(String rawStatus) {
    final value = rawStatus.toLowerCase();
    if (value == 'good') return 'fresh_healthy';
    if (value == 'defective') return 'suspected_spoilage';
    return null;
  }
}
