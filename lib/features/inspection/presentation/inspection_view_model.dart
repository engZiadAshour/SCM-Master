import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_drafts_database.dart';
import '../../../core/utils/image_pre_validator.dart';
import '../data/inspection_model.dart';
import '../data/inspection_repository.dart';
import '../data/models/inspection_draft_model.dart';

enum InspectionPhase { idle, uploading, processing, completed, failed }

class InspectionViewModel extends ChangeNotifier {
  InspectionViewModel(this._repository, this._api);

  InspectionRepository _repository;
  final ApiClient _api;

  void updateRepository(InspectionRepository repository) =>
      _repository = repository;

  InspectionPhase phase = InspectionPhase.idle;
  InspectionModel? inspection;
  String? errorMessage;
  bool _isSubmitting = false;
  Timer? _pollTimer;
  int _pollAttempts = 0;
  int pendingDraftCount = 0;
  List<InspectionModel> history = [];
  bool isLoadingHistory = false;
  String? historyError;
  static const _maxPollAttempts = 30;

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> submit({
    required String imagePath,
    required String productType,
    String? batchId,
  }) async {
    if (_isSubmitting) return;
    if (imagePath.trim().isEmpty) {
      phase = InspectionPhase.failed;
      errorMessage = 'لم يتم تحديد صورة للفحص. ارجع واختر صورة أولًا.';
      notifyListeners();
      return;
    }
    // Backend v1.0 ingest records a provided verdict; it does not run the
    // model on mobile uploads. State it honestly until an inference path for
    // the app is approved.
    if (!AppConfig.useMockData && !AppConfig.supportsInspectionUpload) {
      phase = InspectionPhase.failed;
      errorMessage = 'رفع الصور للتحليل غير متاح في الخادم الحالي '
          '(Backend v1.0 لا ينفذ الموديل على صور الموبايل بعد). '
          'ستُمكَّن هذه الشاشة تلقائيًا عند اعتماد مسار التحليل للتطبيق.';
      notifyListeners();
      return;
    }

    _isSubmitting = true;
    _pollTimer?.cancel();
    phase = InspectionPhase.uploading;
    inspection = null;
    errorMessage = null;
    notifyListeners();

    final validation = await ImagePreValidator.validate(File(imagePath));
    if (!validation.isValid) {
      phase = InspectionPhase.failed;
      errorMessage = validation.message;
      notifyListeners();
      _isSubmitting = false;
      return;
    }

    final idempotencyKey = const Uuid().v4();
    try {
      inspection = await _repository.create(
        imagePath: imagePath,
        productType: productType,
        batchId: batchId,
        idempotencyKey: idempotencyKey,
      );
      phase = InspectionPhase.processing;
      notifyListeners();
      _pollAttempts = 0;
      _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    } on DioException catch (error) {
      phase = InspectionPhase.failed;
      errorMessage = _api.messageFor(error);
      if (_isNetworkFailure(error)) {
        await _saveOfflineDraft(
            imagePath, productType, batchId, idempotencyKey, errorMessage!);
      }
      notifyListeners();
    } catch (_) {
      phase = InspectionPhase.failed;
      errorMessage = 'تعذر رفع الصورة وإنشاء الفحص. تحقق من الصورة والاتصال.';
      notifyListeners();
    } finally {
      _isSubmitting = false;
    }
  }

  bool _isNetworkFailure(DioException error) => const {
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      }.contains(error.type);

  Future<void> _saveOfflineDraft(
    String imagePath,
    String productType,
    String? batchId,
    String localId,
    String message,
  ) async {
    if (AppConfig.useMockData) return;
    try {
      final source = File(imagePath);
      if (!await source.exists()) {
        throw const FileSystemException('ملف الصورة غير موجود');
      }
      final documents = await getApplicationDocumentsDirectory();
      final ext =
          p.extension(imagePath).isEmpty ? '.jpg' : p.extension(imagePath);
      final persistentPath =
          p.join(documents.path, 'freshguard_draft_$localId$ext');
      await source.copy(persistentPath);
      await LocalDraftsDatabase.instance.save(
        InspectionDraftModel(
          localId: localId,
          localImagePath: persistentPath,
          batchId: (batchId == null || batchId.trim().isEmpty)
              ? 'غير محددة'
              : batchId,
          productType: productType,
          capturedAt: DateTime.now(),
          lastError: message,
        ),
      );
      pendingDraftCount = await LocalDraftsDatabase.instance.count();
      errorMessage =
          'تعذر الاتصال بالخادم؛ حُفظ الفحص كمسودة على الجهاز وسيُعاد '
          'إرساله تلقائيًا عند عودة الاتصال. '
          'المسودات المعلقة: $pendingDraftCount';
    } catch (_) {
      errorMessage =
          '$message تعذر حفظ المسودة محليًا؛ احتفظ بالصورة وأعد المحاولة.';
    }
  }

  // ── History ───────────────────────────────────────────────────────────────

  Future<void> loadHistory() async {
    isLoadingHistory = true;
    historyError = null;
    notifyListeners();

    var remoteItems = <InspectionModel>[];
    try {
      remoteItems = await _repository.listInspections();
    } on DioException catch (e) {
      historyError = _api.messageFor(e);
    } catch (_) {
      historyError = 'تعذر تحميل سجل الفحوصات من الخادم.';
    }

    try {
      final drafts = await LocalDraftsDatabase.instance.pending();
      final localItems = drafts.map(
        (draft) => InspectionModel(
          id: 'LOCAL-${draft.localId.substring(0, draft.localId.length < 8 ? draft.localId.length : 8)}',
          status: 'queued_offline',
          productType: draft.productType,
          batchId: draft.batchId,
          reviewStatus: 'not_required',
          createdAt: draft.capturedAt,
        ),
      );
      history = [...localItems, ...remoteItems];
    } catch (_) {
      history = remoteItems;
      historyError ??= 'تعذر تحميل المسودات المحلية.';
    } finally {
      isLoadingHistory = false;
      notifyListeners();
    }
  }

  // ── Polling ───────────────────────────────────────────────────────────────

  Future<void> _poll() async {
    final current = inspection;
    if (current == null || phase != InspectionPhase.processing) return;
    _pollAttempts++;
    try {
      final updated = await _repository.getById(current.id);
      inspection = updated;
      if (updated.status == 'completed') {
        _pollTimer?.cancel();
        phase = InspectionPhase.completed;
      } else if (updated.status == 'failed') {
        _pollTimer?.cancel();
        phase = InspectionPhase.failed;
        errorMessage = 'تعذر إكمال التحليل على الخادم.';
      } else if (_pollAttempts >= _maxPollAttempts) {
        _pollTimer?.cancel();
        errorMessage =
            'الفحص ما زال في قائمة المعالجة. يمكنك متابعة حالته لاحقًا من السجل.';
      }
      notifyListeners();
    } catch (_) {
      if (_pollAttempts >= _maxPollAttempts) {
        _pollTimer?.cancel();
        errorMessage = 'تعذر تحديث الحالة الآن. احتفظ برقم الفحص وحاول لاحقًا.';
        notifyListeners();
      }
    }
  }

  void stopPolling() => _pollTimer?.cancel();

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
