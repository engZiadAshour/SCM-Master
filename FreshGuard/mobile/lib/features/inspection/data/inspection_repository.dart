import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_response.dart';
import 'inspection_model.dart';

class InspectionRepository {
  InspectionRepository(this._api);

  final ApiClient _api;

  String _idempotencyKey() {
    final random = Random.secure();
    return '${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1 << 32)}';
  }

  String _productCode(String productType) {
    switch (productType.toLowerCase()) {
      case 'بطاطس':
      case 'potato':
        return 'potato';
      case 'برتقال':
      case 'orange':
        return 'orange';
      case 'طماطم':
      case 'tomato':
        return 'tomato';
      case 'تفاح':
      case 'apple':
        return 'apple';
      default:
        return productType;
    }
  }

  Future<InspectionModel> create({
    required String imagePath,
    required String productType,
    String? batchId,
    String? idempotencyKey,
  }) async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return InspectionModel(
        id: 'FG-DEMO-${DateTime.now().millisecondsSinceEpoch % 100000}',
        status: 'processing',
        productType: _productCode(productType),
        batchId: batchId,
        createdAt: DateTime.now(),
      );
    }

    final file = File(imagePath);
    if (!await file.exists()) {
      throw const FileSystemException('Image file not found');
    }
    final form = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        imagePath,
        filename: imagePath.split(Platform.pathSeparator).last,
      ),
      'product_type': _productCode(productType),
      if (batchId != null && int.tryParse(batchId) != null)
        'batch_id': int.parse(batchId),
    });
    final response = await _api.dio.post(
      ApiEndpoints.inspectionsCreate,
      data: form,
      options: Options(
        headers: {
          'X-Idempotency-Key': idempotencyKey ?? _idempotencyKey(),
          'Connection': 'close',
        },
      ),
    );
    final payload = ApiEnvelope.dataMap(response.data);
    final inspection = payload['inspection'];
    if (inspection is Map) {
      return InspectionModel.fromApi(Map<String, dynamic>.from(inspection));
    }
    return InspectionModel.fromApi(payload);
  }

  Future<VideoAnalysisJob> analyzeVideo({
    required String videoPath,
    required String productType,
    String? batchId,
  }) async {
    if (AppConfig.useMockData) {
      throw StateError('Video analysis requires the live backend.');
    }
    if (!AppConfig.supportsVideoAnalysis) {
      throw StateError('Video analysis is disabled in this app configuration.');
    }
    if (_productCode(productType) != 'orange') {
      throw ArgumentError('Video analysis currently supports orange only.');
    }

    final video = File(videoPath);
    if (!await video.exists()) {
      throw const FileSystemException('Video file not found');
    }

    final form = FormData.fromMap({
      'video': await MultipartFile.fromFile(
        videoPath,
        filename: videoPath.split(Platform.pathSeparator).last,
      ),
      'product_type': 'orange',
      if (batchId != null && int.tryParse(batchId) != null)
        'batch_id': int.parse(batchId),
    });
    final response = await _api.dio.post(
      ApiEndpoints.videoAnalysisCreate,
      data: form,
      options: Options(
        sendTimeout: const Duration(minutes: 2),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    return VideoAnalysisJob.fromApi(ApiEnvelope.dataMap(response.data));
  }

  Future<VideoAnalysisJob> getVideoAnalysisStatus(String jobId) async {
    final response = await _api.dio.get(ApiEndpoints.videoJobStatus(jobId));
    return VideoAnalysisJob.fromApi(ApiEnvelope.dataMap(response.data));
  }

  Future<List<InspectionModel>> listInspections() async {
    if (AppConfig.useMockData) {
      final now = DateTime.now();
      // Rich demo data — clearly varied statuses, products, confidence values
      return [
        InspectionModel(
          id: 'FG-1052',
          status: 'completed',
          productType: 'potato',
          batchId: 'B-2026-107',
          predictedClass: 'fresh_healthy',
          confidence: 0.973,
          reviewRequired: false,
          reviewStatus: 'not_required',
          humanDecision: null,
          createdAt: now.subtract(const Duration(minutes: 15)),
        ),
        InspectionModel(
          id: 'FG-1051',
          status: 'completed',
          productType: 'orange',
          batchId: 'B-2026-106',
          predictedClass: 'suspected_spoilage',
          confidence: 0.624,
          reviewRequired: true,
          reviewStatus: 'pending_review',
          humanDecision: null,
          createdAt: now.subtract(const Duration(minutes: 42)),
        ),
        InspectionModel(
          id: 'FG-1050',
          status: 'completed',
          productType: 'tomato',
          batchId: 'B-2026-105',
          predictedClass: 'fresh_healthy',
          confidence: 0.918,
          reviewRequired: false,
          reviewStatus: 'not_required',
          humanDecision: null,
          createdAt: now.subtract(const Duration(hours: 1, minutes: 10)),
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
          humanDecision: null,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        InspectionModel(
          id: 'FG-1048',
          status: 'completed',
          productType: 'potato',
          batchId: 'B-2026-104',
          predictedClass: 'fresh_healthy',
          confidence: 0.961,
          reviewRequired: false,
          reviewStatus: 'not_required',
          humanDecision: null,
          createdAt: now.subtract(const Duration(hours: 3)),
        ),
        InspectionModel(
          id: 'FG-1047',
          status: 'completed',
          productType: 'orange',
          batchId: 'B-2026-104',
          predictedClass: 'suspected_spoilage',
          confidence: 0.713,
          reviewRequired: true,
          reviewStatus: 'accepted',
          humanDecision: 'accepted',
          createdAt: now.subtract(const Duration(hours: 4)),
        ),
        InspectionModel(
          id: 'FG-1046',
          status: 'completed',
          productType: 'tomato',
          batchId: 'B-2026-103',
          predictedClass: 'fresh_healthy',
          confidence: 0.887,
          reviewRequired: false,
          reviewStatus: 'not_required',
          humanDecision: null,
          createdAt: now.subtract(const Duration(hours: 5)),
        ),
        InspectionModel(
          id: 'FG-1045',
          status: 'completed',
          productType: 'potato',
          batchId: 'B-2026-103',
          predictedClass: 'suspected_spoilage',
          confidence: 0.692,
          reviewRequired: true,
          reviewStatus: 'rejected',
          humanDecision: 'rejected',
          createdAt: now.subtract(const Duration(hours: 6)),
        ),
        InspectionModel(
          id: 'FG-1044',
          status: 'completed',
          productType: 'apple',
          batchId: 'B-2026-102',
          predictedClass: 'fresh_healthy',
          confidence: 0.945,
          reviewRequired: false,
          reviewStatus: 'not_required',
          humanDecision: null,
          createdAt: now.subtract(const Duration(hours: 8)),
        ),
        InspectionModel(
          id: 'FG-1043',
          status: 'completed',
          productType: 'orange',
          batchId: 'B-2026-102',
          predictedClass: 'fresh_healthy',
          confidence: 0.932,
          reviewRequired: false,
          reviewStatus: 'not_required',
          humanDecision: null,
          createdAt: now.subtract(const Duration(hours: 10)),
        ),
      ];
    }

    // Backend v1.0 history source: latest supervisor feed (limit only, no
    // pagination). A per-role history route can replace this constant later
    // without touching the UI layer.
    final response = await _api.dio.get(
      ApiEndpoints.supervisorInspections,
      queryParameters: {'limit': 100},
    );
    final items = ApiEnvelope.dataList(
      response.data,
      listKeys: const ['inspections', 'items'],
    );
    return items
        .map((item) =>
            InspectionModel.fromApi(Map<String, dynamic>.from(item as Map)))
        .toList(growable: false);
  }

  Future<InspectionModel> getById(String id) async {
    if (AppConfig.useMockData) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return InspectionModel(
        id: id,
        status: 'completed',
        productType: 'potato',
        batchId: 'B-2026-107',
        predictedClass: 'fresh_healthy',
        confidence: 0.965,
        reviewRequired: false,
        reviewStatus: 'not_required',
        createdAt: DateTime.now(),
      );
    }
    // Backend v1.0 single-inspection detail: {inspection: {...}}.
    final response = await _api.dio.get(
      ApiEndpoints.qualityInspectionDetails(Uri.encodeComponent(id)),
    );
    final payload = ApiEnvelope.dataMap(response.data);
    final inspection = payload['inspection'];
    return InspectionModel.fromApi(
      inspection is Map ? Map<String, dynamic>.from(inspection) : payload,
    );
  }
}

class VideoAnalysisJob {
  const VideoAnalysisJob({
    required this.jobId,
    required this.stage,
    required this.progressPercentage,
    required this.processedFrames,
    required this.totalFrames,
    required this.goodCount,
    required this.badCount,
    this.error,
    this.savedInspections,
  });

  final String jobId;
  final String stage;
  final int progressPercentage;
  final int processedFrames;
  final int totalFrames;
  final int goodCount;
  final int badCount;
  final String? error;
  final int? savedInspections;

  bool get isComplete => stage == 'completed';
  bool get hasFailed => stage == 'failed';

  factory VideoAnalysisJob.fromApi(Map<String, dynamic> json) {
    final stats = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'] as Map)
        : const <String, dynamic>{};
    int number(Object? value) => value is num ? value.toInt() : 0;
    final jobId = '${json['job_id'] ?? ''}';
    if (jobId.isEmpty) {
      throw const FormatException('Video job response did not contain job_id.');
    }

    return VideoAnalysisJob(
      jobId: jobId,
      stage: '${json['stage'] ?? json['status'] ?? 'queued'}',
      progressPercentage: number(json['progress_percentage']),
      processedFrames: number(json['processed_frames']),
      totalFrames: number(json['total_frames']),
      goodCount: number(stats['good']),
      badCount: number(stats['bad']),
      error: json['error']?.toString(),
      savedInspections: json['saved_inspections'] is num
          ? (json['saved_inspections'] as num).toInt()
          : null,
    );
  }
}
