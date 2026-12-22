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
  bool _pollInFlight = false;
  bool _isDisposed = false;
  Timer? _pollTimer;
  int _pollAttempts = 0;
  int _submissionGeneration = 0;
  int pendingDraftCount = 0;
  List<InspectionModel> history = [];
  bool isLoadingHistory = false;
  String? historyError;
  static const _maxPollAttempts = 30;

  int get submissionGeneration => _submissionGeneration;

  /// Clears any previous inspection result/error before starting a new flow.
  void reset() {
    _submissionGeneration++;
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollInFlight = false;
    _pollAttempts = 0;
    _isSubmitting = false;
    phase = InspectionPhase.idle;
    inspection = null;
    errorMessage = null;
    if (!_isDisposed) notifyListeners();
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> submit({
    required String imagePath,
    required String productType,
    String? batchId,
  }) async {
    if (_isSubmitting) return;
    if (imagePath.trim().isEmpty) {
      _submissionGeneration++;
      phase = InspectionPhase.failed;
      inspection = null;
      errorMessage = 'لم يتم تحديد صورة للفحص. ارجع واختر صورة أولًا.';
      notifyListeners();
      return;
    }
    if (!AppConfig.useMockData && !AppConfig.supportsInspectionUpload) {
      _submissionGeneration++;
      phase = InspectionPhase.failed;
      inspection = null;
      errorMessage = 'رفع الصور للتحليل غير متاح في إعدادات التطبيق الحالية.';
      notifyListeners();
      return;
    }

    final gen = ++_submissionGeneration;
    _isSubmitting = true;
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollInFlight = false;
    phase = InspectionPhase.uploading;
    inspection = null;
    errorMessage = null;
    notifyListeners();

    final validation = await ImagePreValidator.validate(File(imagePath));
    if (_isDisposed || gen != _submissionGeneration) {
      _isSubmitting = false;
      return;
    }
    if (!validation.isValid) {
      phase = InspectionPhase.failed;
      errorMessage = validation.message;
      notifyListeners();
      _isSubmitting = false;
      return;
    }

    final idempotencyKey = const Uuid().v4();
    try {
      final created = await _repository.create(
        imagePath: imagePath,
        productType: productType,
        batchId: batchId,
        idempotencyKey: idempotencyKey,
      );
      if (_isDisposed || gen != _submissionGeneration) return;
      inspection = created;
      _pollAttempts = 0;
      _pollInFlight = false;
      if (created.status == 'completed' || created.status == 'failed') {
        phase = created.status == 'completed'
            ? InspectionPhase.completed
            : InspectionPhase.failed;
        if (phase == InspectionPhase.failed) {
          errorMessage = 'تعذر إكمال التحليل على الخادم.';
        }
      } else {
        phase = InspectionPhase.processing;
        _schedulePoll();
      }
      notifyListeners();
    } on DioException catch (error) {
      if (_isDisposed || gen != _submissionGeneration) return;
      phase = InspectionPhase.failed;
      errorMessage = _api.messageFor(error);
      if (_isNetworkFailure(error)) {
        await _saveOfflineDraft(
            imagePath, productType, batchId, idempotencyKey, errorMessage!);
      }
      if (!_isDisposed && gen == _submissionGeneration) {
        notifyListeners();
      }
    } catch (_) {
      if (_isDisposed || gen != _submissionGeneration) return;
      phase = InspectionPhase.failed;
      errorMessage = 'تعذر رفع الصورة وإنشاء الفحص. تحقق من الصورة والاتصال.';
      notifyListeners();
    } finally {
      if (gen == _submissionGeneration) {
        _isSubmitting = false;
      }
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
    if (_pollInFlight) return;
    final current = inspection;
    if (current == null || phase != InspectionPhase.processing) return;
    final gen = _submissionGeneration;
    _pollInFlight = true;
    _pollAttempts++;
    try {
      final updated = await _repository.getById(current.id);
      if (_isDisposed || gen != _submissionGeneration) return;
      inspection = updated;
      if (updated.status == 'completed') {
        _pollTimer?.cancel();
        _pollTimer = null;
        phase = InspectionPhase.completed;
      } else if (updated.status == 'failed') {
        _pollTimer?.cancel();
        _pollTimer = null;
        phase = InspectionPhase.failed;
        errorMessage = 'تعذر إكمال التحليل على الخادم.';
      } else if (_pollAttempts >= _maxPollAttempts) {
        _pollTimer?.cancel();
        _pollTimer = null;
        phase = InspectionPhase.failed;
        errorMessage =
            'الفحص ما زال في قائمة المعالجة. يمكنك متابعة حالته لاحقًا من السجل.';
      }
      notifyListeners();
    } catch (_) {
      if (!_isDisposed &&
          gen == _submissionGeneration &&
          _pollAttempts >= _maxPollAttempts) {
        _pollTimer?.cancel();
        _pollTimer = null;
        phase = InspectionPhase.failed;
        errorMessage = 'تعذر تحديث الحالة الآن. احتفظ برقم الفحص وحاول لاحقًا.';
        notifyListeners();
      }
    } finally {
      if (gen == _submissionGeneration) {
        _pollInFlight = false;
        if (!_isDisposed &&
            phase == InspectionPhase.processing &&
            _pollAttempts < _maxPollAttempts) {
          _schedulePoll();
        }
      }
    }
  }

  void _schedulePoll() {
    if (_isDisposed) return;
    _pollTimer?.cancel();
    _pollTimer = Timer(const Duration(seconds: 2), _poll);
  }

  void stopPolling() => _pollTimer?.cancel();

  @override
  void dispose() {
    _isDisposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}
