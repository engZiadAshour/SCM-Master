class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'https://YOUR-API-BASE-URL/api/v1');
  static const bool useMockData =
      bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true);
  static bool get hasConfiguredApiUrl =>
      !apiBaseUrl.contains('YOUR-API-BASE-URL') &&
      Uri.tryParse(apiBaseUrl)?.hasAuthority == true;
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // ── Backend capability switches ──────────────────────────────────────────
  // Each flag mirrors a boundary documented in the official Backend API guide
  // and INTEGRATION_BINDINGS.md. UI flows check these flags and show an honest
  // "not available on the server yet" state instead of calling a missing
  // endpoint. Binding future backend work = confirm the capability in the
  // guide, flip the flag here, and keep route strings in ApiEndpoints.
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

  // Not shipped in Backend v1.0 (documented gaps — keep OFF until agreed):
  static const bool supportsAuth =
      false; // guide §1: "لا يوجد تسجيل دخول أو توكن حاليًا"
  static const bool supportsInspectionUpload =
      false; // ingest records a provided verdict; mobile inference path not yet approved
  static const bool supportsReviewDecision =
      false; // no accept/reject/notes API in v1.0
  static const bool supportsAgentAssistant =
      false; // agent endpoints only log/save text; no generation service
  static const bool supportsBatchDetails =
      false; // batch-by-id API absent (current-batch only); UI stays gated
  static const bool supportsWebSocketFeed =
      false; // guide recommends 3–5s polling instead; stop timers off-screen
  static const bool supportsPushNotifications = false; // in-app alerts only
  static const bool supportsVideoAnalysis =
      false; // recorded-video pipeline is a PC-side CV bridge; no mobile upload API yet
}
