import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_response.dart';

class ExecutiveMetrics {
  const ExecutiveMetrics({
    required this.totalProductionKg,
    required this.totalInspections,
    required this.aiSuspected,
    required this.humanRejected,
    required this.actualWasteKg,
    required this.revenue,
    required this.operatingCosts,
    required this.wasteUnitCost,
    this.wastePercent = 0,
    this.netProfitServer,
  });

  final double totalProductionKg;
  final double actualWasteKg;
  final double revenue;
  final double operatingCosts;
  final double wasteUnitCost;

  /// Server-reported waste percentage (Backend v1.0 manager/summary).
  final double wastePercent;

  /// Server-reported net profit; the client never recomputes over it when
  /// present (v1.0 provides `net_profit` directly).
  final double? netProfitServer;

  final int totalInspections;
  final int aiSuspected;
  final int humanRejected;

  // Rejection rate is based on human decisions only — not AI suspicion.
  double get rejectionRate =>
      totalInspections == 0 ? 0 : humanRejected / totalInspections * 100;

  // Waste loss = registered waste kg × unit cost per kg. v1.0 summary has no
  // unit-cost field, so this stays 0 unless a future contract provides it —
  // waste_percent is the server-computed view meanwhile.
  double get wasteLoss => actualWasteKg * wasteUnitCost;

  double get netProfit => netProfitServer ?? (revenue - operatingCosts);

  factory ExecutiveMetrics.fromJson(Map<String, dynamic> json) {
    // Backend v1.0 manager/summary keys: total_production, total_waste,
    // waste_percent, costs, revenue, net_profit. The proposed-contract keys
    // remain as fallbacks so either contract parses.
    final num? revenue =
        json['revenue'] as num? ?? json['total_revenue'] as num?;
    final num? costs = json['costs'] as num? ?? json['total_costs'] as num?;
    final num? production =
        json['total_production'] as num? ?? json['total_production_kg'] as num?;
    final num? waste =
        json['total_waste'] as num? ?? json['actual_waste_kg'] as num?;
    final num? netProfit = json['net_profit'] as num?;
    final num? wastePercent = json['waste_percent'] as num?;
    return ExecutiveMetrics(
      totalProductionKg: production?.toDouble() ?? 0,
      actualWasteKg: waste?.toDouble() ?? 0,
      revenue: revenue?.toDouble() ?? 0,
      operatingCosts: costs?.toDouble() ?? 0,
      wasteUnitCost: (json['waste_unit_cost'] as num?)?.toDouble() ?? 0,
      wastePercent: wastePercent?.toDouble() ?? 0,
      netProfitServer: netProfit?.toDouble(),
      totalInspections: (json['total_inspections_count'] as num?)?.toInt() ?? 0,
      aiSuspected: (json['ai_suspected_count'] as num?)?.toInt() ?? 0,
      humanRejected: (json['human_rejected_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ManagementRepository {
  ManagementRepository(this._api);

  final ApiClient _api;

  Future<ExecutiveMetrics> executiveSummary() async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      // Rich demo metrics for Company Manager dashboard
      return const ExecutiveMetrics(
        totalProductionKg: 84000, // 84 tons
        totalInspections: 1248,
        aiSuspected: 87, // 7% of total flagged
        humanRejected: 42, // 42 human rejections
        actualWasteKg: 320, // 320 kg registered waste (from operational logs)
        revenue: 250000, // 250,000 EGP
        operatingCosts: 190000, // 190,000 EGP
        wasteUnitCost: 22.5, // 22.5 EGP per kg waste
        wastePercent: 0.38, // demo waste percent
        netProfitServer: 60000,
      );
    }
    // Backend v1.0: GET /api/manager/summary (optional from/to filters).
    final response = await _api.dio.get(ApiEndpoints.managerSummary);
    return ExecutiveMetrics.fromJson(ApiEnvelope.dataMap(response.data));
  }

  Future<Map<String, dynamic>> askAssistant(String question) async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 600));

      // Contextual demo responses based on keywords
      final q = question.toLowerCase();

      if (q.contains('هالك') || q.contains('waste')) {
        return {
          'answer':
              'الهالك المسجل في النظام حالياً 320 كجم موزعة على دفعات الإنتاج '
                  'خلال الأسبوع الحالي. يُسجَّل الهالك من سجلات التشغيل '
                  'الفعلية، وليس من قرارات الرفض أو تنبؤات النموذج.',
          'sources': ['DEMO_OPERATIONS_LOG'],
        };
      }
      if (q.contains('ربح') ||
          q.contains('profit') ||
          q.contains('مال') ||
          q.contains('revenue')) {
        return {
          'answer':
              'الإيرادات المسجلة 250,000 ج.م، والتكاليف التشغيلية 190,000 ج.م، '
                  'ما يُعطي صافي ربح تقديري 60,000 ج.م. '
                  'هذه أرقام تجريبية — تأكد من تعريف مكونات التكاليف مع فريق BI.',
          'sources': ['DEMO_FINANCIAL_SUMMARY'],
        };
      }
      if (q.contains('فحص') ||
          q.contains('inspection') ||
          q.contains('جودة') ||
          q.contains('quality')) {
        return {
          'answer': 'إجمالي الفحوصات 1,248 فحص. رفض بشري: 42 (3.4%). '
              'اشتباه AI: 87 حالة. تمت مراجعة 93% من الحالات المُحالة.',
          'sources': ['DEMO_QUALITY_METRICS'],
        };
      }
      if (q.contains('انتاج') ||
          q.contains('دفع') ||
          q.contains('production') ||
          q.contains('batch')) {
        return {
          'answer': 'الإنتاج المسجل هذا الأسبوع 84 طن موزعة على 7 دفعات نشطة. '
              'نسبة الجودة الإجمالية 94.2%. '
              'الدفعة B-2026-107 الأعلى إنتاجاً بـ 2,100 كجم.',
          'sources': ['DEMO_PRODUCTION_REPORT'],
        };
      }

      return {
        'answer': 'وضع تجريبي: هذه إجابة توضيحية. الإجابات الحقيقية تتطلب '
            'اتصالاً ببيانات النظام الفعلية. '
            'جرّب الأسئلة عن: الهالك، الربح، الفحوصات، أو الإنتاج.',
        'sources': ['DEMO_DATA'],
      };
    }

    // Backend v1.0 ships agent log save/list only — no generation service.
    // Answer honestly instead of calling an endpoint that does not exist;
    // /api/internal/query/stats + /overview are the future data tools here.
    if (!AppConfig.supportsAgentAssistant) {
      return {
        'answer':
            'المساعد الذكي التوليدي غير متاح في الخادم الحالي (Backend v1.0 '
                'يوفر تسجيل سجلات المحادثات فقط). البيانات المقروءة متاحة عبر '
                'شاشات التحليلات، وسيتم تمكين المحادثة عند اعتماد خدمة التوليد.',
        'sources': ['INTEGRATION_PENDING'],
      };
    }

    final response = await _api.dio
        .post(ApiEndpoints.agentAsk, data: {'question': question});
    return ApiEnvelope.dataMap(response.data);
  }
}
