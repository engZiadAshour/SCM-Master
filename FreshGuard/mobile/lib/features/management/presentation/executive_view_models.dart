import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/management_repository.dart';

class ExecutiveAnalyticsViewModel extends ChangeNotifier {
  ExecutiveAnalyticsViewModel(this._repository, this._api);
  ManagementRepository _repository;
  final ApiClient _api;
  void updateRepository(ManagementRepository repository) =>
      _repository = repository;
  ExecutiveMetrics? metrics;
  bool isLoading = false;
  String? error;
  bool get isDemo => AppConfig.useMockData;

  Future<void> refresh() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      metrics = await _repository.executiveSummary();
    } on DioException catch (e) {
      error = _api.messageFor(e);
    } catch (_) {
      error = 'تعذر تحميل المؤشرات التنفيذية.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}

class AssistantMessage {
  const AssistantMessage(
      {required this.text, required this.isUser, this.sources = const []});
  final String text;
  final bool isUser;
  final List<String> sources;
}

class AiAssistantViewModel extends ChangeNotifier {
  AiAssistantViewModel(this._repository, this._api) {
    messages.add(const AssistantMessage(
        text:
            'أهلًا بك. اسأل عن مؤشرات الجودة والإنتاج المسجلة. الإجابات الحقيقية تتطلب اتصالًا ببيانات النظام.',
        isUser: false));
  }
  ManagementRepository _repository;
  final ApiClient _api;
  void updateRepository(ManagementRepository repository) =>
      _repository = repository;
  final List<AssistantMessage> messages = [];
  bool isProcessing = false;
  String? error;

  Future<void> send(String query) async {
    final text = query.trim();
    if (text.isEmpty || isProcessing) return;
    messages.add(AssistantMessage(text: text, isUser: true));
    isProcessing = true;
    error = null;
    notifyListeners();
    try {
      final result = await _repository.askAssistant(text);
      final answer =
          '${result['answer'] ?? result['response'] ?? 'لم يرجع الخادم نص إجابة.'}';
      final rawSources = result['sources'] as List? ?? const [];
      messages.add(AssistantMessage(
          text: answer,
          isUser: false,
          sources:
              rawSources.map((e) => e.toString()).toList(growable: false)));
    } on DioException catch (e) {
      error = _api.messageFor(e);
      messages.add(AssistantMessage(text: error!, isUser: false));
    } catch (_) {
      error = 'تعذر الحصول على إجابة من النظام.';
      messages.add(AssistantMessage(text: error!, isUser: false));
    } finally {
      isProcessing = false;
      notifyListeners();
    }
  }
}
