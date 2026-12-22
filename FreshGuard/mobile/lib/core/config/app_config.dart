class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'https://YOUR-API-BASE-URL/api/v1');
  static const String liveFeedUrl =
      String.fromEnvironment('LIVE_FEED_URL', defaultValue: '');
  static const bool useMockData =
      bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true);
  static bool get hasConfiguredApiUrl =>
      !apiBaseUrl.contains('YOUR-API-BASE-URL') &&
      Uri.tryParse(apiBaseUrl)?.hasAuthority == true;
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // ── Backend capability switches ──────────────────────────────────────────
  // UI flows check these flags before calling a backend capability; route
  // strings stay centralized in ApiEndpoints.
  //
  // Live in Backend v1.0 (no auth anywhere — server is LAN-only):
  static const bool supportsQualityReads =
      true; // defects / needs-review / alerts / stats / details
  static const bool supportsSupervisorReads =
      true; // current-batch / inspections / alerts
  static const bool supportsManagerReads =
      true; // summary / daily-report / trends
  static const bool supportsManagerEntries =
      true; // POST production / waste / costs / revenue
  static const bool supportsAlertRead =
      true; // PATCH /api/quality/alerts/:id/read

  // Capability flags for features that are still disabled or added by the
  // current integration:
  static const bool supportsAuth =
      true; // Backend login returns an expiring HMAC-signed token
  static const bool supportsInspectionUpload =
      true; // Backend forwards uploads to the configured AI image service
  static const bool supportsReviewDecision =
      true; // POST /api/quality/inspections/:id/review
  static const bool supportsAgentAssistant =
      true; // Backend provides a data-grounded system assistant
  static const bool supportsVideoAnalysis =
      true; // Backend proxies video jobs to CV and saves completed fruit results
  static const bool supportsBatchDetails =
      false; // batch-by-id API absent (current-batch only); UI stays gated
  static const bool supportsWebSocketFeed =
      true; // Authenticated live inspection feed at /live/inspections
  static const bool supportsPushNotifications = false; // in-app alerts only
}
