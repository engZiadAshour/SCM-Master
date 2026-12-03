import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../inspection/data/inspection_model.dart';
import '../data/quality_review_repository.dart';

class QualityReviewViewModel extends ChangeNotifier {
  QualityReviewViewModel(this._repository, this._api);
  QualityReviewRepository _repository;
  final ApiClient _api;
  void updateRepository(QualityReviewRepository repository) =>
      _repository = repository;

  bool isLoading = false;
  bool isSubmitting = false;
  String? error;
  List<InspectionModel> pending = [];
  List<QualityAlert> alertItems = [];
  bool get isDemo => AppConfig.useMockData;

  Future<void> loadPending({bool silent = false}) async {
    if (!silent) {
      isLoading = true;
      error = null;
      notifyListeners();
    }
    try {
      pending = await _repository.pendingReviews();
      error = null;
    } on DioException catch (e) {
      error = _api.messageFor(e);
    } catch (_) {
      error = 'تعذر تحميل قائمة المراجعات.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Marks an alert read (Backend v1.0 PATCH endpoint) and reflects the
  /// change locally without refetching the whole list.
  Future<bool> markRead(String alertId) async {
    try {
      final ok = await _repository.markAlertRead(alertId);
      if (ok) {
        alertItems = [
          for (final alert in alertItems)
            if (alert.id == alertId) alert.copyWith(isRead: true) else alert,
        ];
      }
      notifyListeners();
      return ok;
    } on DioException catch (e) {
      error = _api.messageFor(e);
      notifyListeners();
      return false;
    } catch (_) {
      error = 'تعذر تحديد التنبيه كمقروء. حاول مرة أخرى.';
      notifyListeners();
      return false;
    }
  }

  Future<void> loadAlerts() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      alertItems = await _repository.alerts();
    } on DioException catch (e) {
      error = _api.messageFor(e);
    } catch (_) {
      error = 'تعذر تحميل تنبيهات الجودة.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> decide(
      {required String inspectionId,
      required String decision,
      String? notes}) async {
    // Backend v1.0 has no accept/reject API — decisions stay view-only with
    // an honest message until the review submission contract ships.
    if (!AppConfig.useMockData && !AppConfig.supportsReviewDecision) {
      error = 'تسجيل قرار المراجعة غير متاح في الخادم الحالي '
          '(Backend v1.0 لا يوفر API قبول/رفض). القرار للعرض فقط الآن.';
      notifyListeners();
      return false;
    }
    if (isSubmitting) return false;
    isSubmitting = true;
    error = null;
    notifyListeners();
    try {
      await _repository.submitDecision(
          inspectionId: inspectionId, decision: decision, notes: notes);
      pending = pending.where((item) => item.id != inspectionId).toList();
      return true;
    } on DioException catch (e) {
      error = _api.messageFor(e);
      return false;
    } catch (_) {
      error = 'تعذر حفظ القرار. لم يتم تغيير حالة الفحص.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}
