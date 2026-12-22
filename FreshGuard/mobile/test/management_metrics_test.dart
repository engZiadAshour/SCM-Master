import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/features/management/data/management_repository.dart';

void main() {
  group('ExecutiveMetrics calculations', () {
    const metrics = ExecutiveMetrics(
      totalProductionKg: 12500,
      totalInspections: 240,
      aiSuspected: 24,
      humanRejected: 12,
      actualWasteKg: 180,
      revenue: 250000,
      operatingCosts: 190000,
      wasteUnitCost: 20,
    );
    test('human rejection rate uses human decisions, not AI suspicion', () {
      expect(metrics.rejectionRate, 5.0);
    });
    test('waste loss uses only registered waste kilograms', () {
      expect(metrics.wasteLoss, 3600.0);
    });
    test('net profit follows revenue minus operating costs', () {
      expect(metrics.netProfit, 60000.0);
    });
  });

  group('ExecutiveMetrics.fromJson — Backend v1.0 manager/summary keys', () {
    final metrics = ExecutiveMetrics.fromJson({
      'total_production': 1000,
      'total_waste': 40,
      'waste_percent': 4,
      'costs': 500,
      'revenue': 900,
      'net_profit': 400,
    });

    test('maps v1.0 fields and prefers the server-reported net profit', () {
      expect(metrics.totalProductionKg, 1000.0);
      expect(metrics.actualWasteKg, 40.0);
      expect(metrics.wastePercent, 4.0);
      expect(metrics.revenue, 900.0);
      expect(metrics.operatingCosts, 500.0);
      expect(metrics.netProfit, 400.0); // server value, not recomputed
    });

    test('falls back to revenue − costs when net_profit is absent', () {
      final withoutNet = ExecutiveMetrics.fromJson({
        'costs': 500,
        'revenue': 900,
      });
      expect(withoutNet.netProfit, 400.0);
    });
  });
}
