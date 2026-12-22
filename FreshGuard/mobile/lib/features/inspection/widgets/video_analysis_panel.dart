import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/video_pre_validator.dart';
import '../data/inspection_repository.dart';

class VideoAnalysisPanel extends StatefulWidget {
  const VideoAnalysisPanel({
    super.key,
    required this.videoPath,
    required this.productCode,
    required this.batchId,
    required this.isAr,
    this.autoStart = false,
  });

  final String videoPath;
  final String productCode;
  final String batchId;
  final bool isAr;
  final bool autoStart;

  @override
  State<VideoAnalysisPanel> createState() => _VideoAnalysisPanelState();
}

class _VideoAnalysisPanelState extends State<VideoAnalysisPanel> {
  VideoAnalysisJob? _job;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startAnalysis();
      });
    }
  }

  bool get _isOrange =>
      widget.productCode.toLowerCase() == 'orange' ||
      widget.productCode == 'برتقال';

  Future<void> _startAnalysis() async {
    if (_busy) return;
    final repository = context.read<InspectionRepository>();
    final api = context.read<ApiClient>();
    setState(() {
      _busy = true;
      _error = null;
      _job = null;
    });

    try {
      final validation =
          await VideoPreValidator.validate(File(widget.videoPath));
      if (!validation.isValid) {
        throw StateError(validation.message ?? 'Invalid video file.');
      }
      final job = await repository.analyzeVideo(
        videoPath: widget.videoPath,
        productType: widget.productCode,
        batchId: widget.batchId,
      );
      if (!mounted) return;
      setState(() => _job = job);
      await _pollUntilFinished(repository, job);
    } on DioException catch (error) {
      if (mounted) setState(() => _error = api.messageFor(error));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resumePolling() async {
    final job = _job;
    if (_busy || job == null || job.isComplete || job.hasFailed) return;
    final repository = context.read<InspectionRepository>();
    final api = context.read<ApiClient>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _pollUntilFinished(repository, job);
    } on DioException catch (error) {
      if (mounted) setState(() => _error = api.messageFor(error));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pollUntilFinished(
    InspectionRepository repository,
    VideoAnalysisJob current,
  ) async {
    var job = current;
    while (mounted && !job.isComplete && !job.hasFailed) {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      job = await repository.getVideoAnalysisStatus(job.jobId);
      if (!mounted) return;
      setState(() => _job = job);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    if (!_isOrange) {
      return _messageCard(
        isAr
            ? 'تحليل الفيديو متاح حاليًا للبرتقال فقط.'
            : 'Video analysis currently supports oranges only.',
        AppColors.warning,
        AppColors.warningBg,
      );
    }
    if (AppConfig.useMockData || !AppConfig.supportsVideoAnalysis) {
      return _messageCard(
        isAr
            ? 'تحليل الفيديو يحتاج اتصالًا مباشرًا بالـBackend وخدمة الرؤية الحاسوبية.'
            : 'Video analysis requires the live backend and computer-vision service.',
        AppColors.warning,
        AppColors.warningBg,
      );
    }

    final job = _job;
    final progress = job == null ? 0 : job.progressPercentage.clamp(0, 100);
    final canResume = job != null && !job.isComplete && !job.hasFailed;
    final canRetryUpload = job?.hasFailed ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? 'تحليل الفيديو على الخادم' : 'Analyze video on server',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (job != null) ...[
              Text(_stageLabel(job.stage, isAr)),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: job.totalFrames > 0 ? progress / 100 : null,
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'الإطارات: ${job.processedFrames} / ${job.totalFrames}  ·  '
                        'جيد: ${job.goodCount}  ·  به عيوب: ${job.badCount}'
                    : 'Frames: ${job.processedFrames} / ${job.totalFrames}  ·  '
                        'Good: ${job.goodCount}  ·  Defective: ${job.badCount}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (job.isComplete)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    isAr
                        ? 'اكتمل التحليل وحُفظ ${job.savedInspections ?? 0} فحصًا في النظام.'
                        : 'Analysis complete. ${job.savedInspections ?? 0} inspections saved.',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (job.hasFailed)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    job.error ??
                        (isAr
                            ? 'فشل تحليل الفيديو.'
                            : 'Video analysis failed.'),
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
            if (job == null || canResume || canRetryUpload) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy
                    ? null
                    : canResume
                        ? _resumePolling
                        : _startAnalysis,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(canResume ? Icons.refresh_rounded : Icons.analytics),
                label: Text(
                  _busy
                      ? (isAr ? 'جارٍ التحليل...' : 'Analyzing...')
                      : canResume
                          ? (isAr ? 'متابعة الحالة' : 'Resume status')
                          : canRetryUpload
                              ? (isAr ? 'إعادة رفع الفيديو' : 'Upload again')
                              : (isAr
                                  ? 'ابدأ التحليل الحقيقي'
                                  : 'Start real analysis'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _stageLabel(String stage, bool isAr) => switch (stage) {
        'queued' => isAr ? 'الفيديو في قائمة الانتظار' : 'Video queued',
        'processing' => isAr ? 'جارٍ تحليل الفيديو...' : 'Analyzing video...',
        'completed' => isAr ? 'اكتمل التحليل' : 'Analysis complete',
        'failed' => isAr ? 'فشل التحليل' : 'Analysis failed',
        _ => stage,
      };

  Widget _messageCard(String message, Color color, Color background) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Text(message, style: TextStyle(color: color, height: 1.5)),
      );
}
