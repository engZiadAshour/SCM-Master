import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/batch_repository.dart';
import '../data/models/batch_details_model.dart';

class BatchDetailsViewModel extends ChangeNotifier {
  BatchDetailsViewModel(this._repository, this._api);
  BatchRepository _repository;
  final ApiClient _api;
  void updateRepository(BatchRepository repository) => _repository = repository;
  BatchDetailsModel? data;
  bool isLoading = false;
  String? error;
  bool get isDemo => AppConfig.useMockData;

  Future<void> load(String batchId) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      data = await _repository.getDetails(batchId);
    } on DioException catch (e) {
      error = _api.messageFor(e);
    } catch (_) {
      error = 'تعذر تحميل تفاصيل الدفعة.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
