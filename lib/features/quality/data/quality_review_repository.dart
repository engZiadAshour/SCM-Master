import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_response.dart';
import '../../inspection/data/inspection_model.dart';

class QualityAlert {
  const QualityAlert({
    required this.id,
    required this.inspectionId,
    required this.batchId,
    required this.title,
    required this.description,
    required this.severity,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String inspectionId;
  final String batchId;
  final String title;
  final String description;
  final String severity;
  final DateTime createdAt;
  final bool isRead;

  QualityAlert copyWith({bool? isRead}) => QualityAlert(
        id: id,
        inspectionId: inspectionId,
        batchId: batchId,
        title: title,
        description: description,
        severity: severity,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
      );

  factory QualityAlert.fromJson(Map<String, dynamic> json) {
    // Backend v1.0 alert shape: {id, batch_id, type, message, defect_rate,
    // is_read (0/1 from SQLite), created_at}. is_read can arrive as int —
    // accept 0/1 and booleans. Supervisor alerts carry `message` instead of
    // title/description.
    final type = (json['type'] ?? '').toString();
    final readFlag = json['is_read'];
    final titleCandidate = (json['title'] ?? json['message'] ?? '').toString();
    final descriptionCandidate =
        (json['description'] ?? json['message'] ?? '').toString();
    return QualityAlert(
      id: '${json['alert_id'] ?? json['id'] ?? ''}',
      inspectionId: '${json['inspection_id'] ?? ''}',
      batchId: '${json['batch_id'] ?? '—'}',
      title: titleCandidate.isEmpty ? 'تنبيه جودة' : titleCandidate,
      description: descriptionCandidate,
      severity:
          (json['severity'] ?? (type == 'defect_rate' ? 'critical' : 'warning'))
              .toString(),
      createdAt:
          DateTime.tryParse('${json['created_at'] ?? ''}') ?? DateTime.now(),
      isRead: readFlag == true || readFlag == 1 || readFlag == '1',
    );
  }
}

class QualityReviewRepository {
  QualityReviewRepository(this._api);

  final ApiClient _api;

  Future<List<InspectionModel>> pendingReviews() async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      final now = DateTime.now();
      // Rich demo data: 5 pending reviews with varied products & confidence
      return [
        InspectionModel(
          id: 'FG-1051',
          status: 'completed',
          productType: 'orange',
          batchId: 'B-2026-106',
          predictedClass: 'suspected_spoilage',
          confidence: 0.624,
          reviewRequired: true,
          reviewStatus: 'pending_review',
          createdAt: now.subtract(const Duration(minutes: 42)),
        ),
        InspectionModel(
          id: 'FG-1049',
          status: 'completed',
          productType: 'apple',
          batchId: 'B-2026-105',
          predictedClass: 'uncertain',
          confidence: 0.571,
          reviewRequired: true,
          reviewStatus: 'pending_review',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        InspectionModel(
          id: 'FG-1038',
          status: 'completed',
          productType: 'potato',
          batchId: 'B-2026-104',
          predictedClass: 'suspected_spoilage',
          confidence: 0.712,
          reviewRequired: true,
          reviewStatus: 'pending_review',
          createdAt: now.subtract(const Duration(hours: 3, minutes: 20)),
        ),
        InspectionModel(
          id: 'FG-1032',
          status: 'completed',
          productType: 'tomato',
          batchId: 'B-2026-103',
          predictedClass: 'suspected_spoilage',
          confidence: 0.843,
          reviewRequired: true,
          reviewStatus: 'pending_review',
          createdAt: now.subtract(const Duration(hours: 5)),
        ),
        InspectionModel(
          id: 'FG-1029',
          status: 'completed',
          productType: 'orange',
          batchId: 'B-2026-102',
          predictedClass: 'uncertain',
          confidence: 0.517,
          reviewRequired: true,
          reviewStatus: 'pending_review',
          createdAt: now.subtract(const Duration(hours: 7)),
        ),
      ];
    }
    // Backend v1.0: GET /api/quality/needs-review?limit=&offset= (offset
    // paging; fewer rows than limit means end of list).
    final response = await _api.dio.get(
      ApiEndpoints.qualityNeedsReview,
      queryParameters: {'limit': 100, 'offset': 0},
    );
    final items = ApiEnvelope.dataList(
      response.data,
      listKeys: const ['inspections', 'needs_review', 'items'],
    );
    return items
        .map((item) =>
            InspectionModel.fromApi(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  /// v1.0 has no accept/reject API — submission stays gated by
  /// [AppConfig.supportsReviewDecision]; the route is ready for the future
  /// contract via ApiEndpoints.
  Future<void> submitDecision({
    required String inspectionId,
    required String decision,
    String? notes,
  }) async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      return;
    }
    await _api.dio.post(
      ApiEndpoints.inspectionReview(inspectionId),
      data: {
        'decision': decision,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  /// Marks an alert read. Backend v1.0: PATCH /api/quality/alerts/:id/read
  /// → 200 {id, is_read:true} or 404 when missing.
  Future<bool> markAlertRead(String alertId) async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      return true;
    }
    final response = await _api.dio.patch(
      ApiEndpoints.qualityAlertMarkRead(Uri.encodeComponent(alertId)),
    );
    return response.statusCode == 200;
  }

  Future<List<QualityAlert>> alerts() async {
    if (AppConfig.useMockData) {
      final now = DateTime.now();
      // 4 alerts: 2 critical, 2 warning — different batches and times
      return [
        QualityAlert(
          id: 'ALT-904',
          inspectionId: 'FG-1051',
          batchId: 'B-2026-106',
          title: 'عينة برتقال — اشتباه تلف عالٍ',
          description:
              'ثقة النموذج 62.4% — توجد عينة تحتاج مراجعة عاجلة قبل استكمال الدفعة.',
          severity: 'critical',
          createdAt: now.subtract(const Duration(minutes: 42)),
        ),
        QualityAlert(
          id: 'ALT-903',
          inspectionId: 'FG-1049',
          batchId: 'B-2026-105',
          title: 'نتيجة غير حاسمة — تفاح',
          description:
              'النموذج غير متأكد من التصنيف. يُرجى مراجعة العينة يدوياً.',
          severity: 'critical',
          createdAt: now.subtract(const Duration(hours: 2)),
          isRead: false,
        ),
        QualityAlert(
          id: 'ALT-902',
          inspectionId: 'FG-1038',
          batchId: 'B-2026-104',
          title: 'مراجعة بطاطس — الدفعة B-2026-104',
          description: 'ثلاث عينات بطاطس تحتاج مراجعة بشرية في هذه الدفعة.',
          severity: 'warning',
          createdAt: now.subtract(const Duration(hours: 3, minutes: 20)),
          isRead: true,
        ),
        QualityAlert(
          id: 'ALT-901',
          inspectionId: 'FG-1029',
          batchId: 'B-2026-102',
          title: 'نتيجة برتقال غير محددة',
          description:
              'ثقة النموذج أقل من 55%، الحالة تحتاج متابعة من مدير الجودة.',
          severity: 'warning',
          createdAt: now.subtract(const Duration(hours: 7)),
          isRead: true,
        ),
      ];
    }
    // Backend v1.0: GET /api/quality/alerts (all alerts; unread filtering is
    // a supervisor-side query param).
    final response = await _api.dio.get(ApiEndpoints.qualityAlerts);
    final items = ApiEnvelope.dataList(
      response.data,
      listKeys: const ['alerts', 'items'],
    );
    return items
        .map((item) =>
            QualityAlert.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
