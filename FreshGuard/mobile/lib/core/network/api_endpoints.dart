/// Central catalog of every backend route the mobile app may call.
///
/// Two groups are kept deliberately separate:
///
///  **Group A — Backend v1.0 (frozen, confirmed by the backend team report).**
///   Read-only supervisor/quality/manager endpoints plus operational data
///   entry. Base URL has NO `/api/v1` suffix: `http://<SERVER-IP>:3000`.
///
///  **Extended integration routes** add AI-backed image analysis and a
///   data-grounded assistant and human review decisions. Auth, batch details,
///   and the mobile WebSocket feed remain unavailable.
///
/// Never hardcode route strings in repositories — reference this catalog.
class ApiEndpoints {
  ApiEndpoints._();

  static const String v1Prefix = '/api';

  // ── Group A — Backend v1.0 (live) ────────────────────────────────────────
  static const String health = '/health';
  static const String docs = '/docs';

  // Supervisor
  static const String supervisorCurrentBatch =
      '$v1Prefix/supervisor/current-batch'; // ?line_id=1
  static const String supervisorInspections =
      '$v1Prefix/supervisor/inspections'; // ?limit=20&line_id=1
  static const String supervisorAlerts =
      '$v1Prefix/supervisor/alerts'; // ?unread=true

  // Quality
  static const String qualityDefects = '$v1Prefix/quality/defects';
  static const String qualityNeedsReview =
      '$v1Prefix/quality/needs-review'; // ?limit=100&offset=0
  static String qualityInspectionDetails(String id) =>
      '$v1Prefix/quality/inspections/$id';
  static String qualityInspectionReview(String id) =>
      '$v1Prefix/quality/inspections/$id/review';
  static const String qualityDefectsByType =
      '$v1Prefix/quality/stats/defects-by-type';
  static const String qualityAlerts = '$v1Prefix/quality/alerts';
  static String qualityAlertMarkRead(String id) =>
      '$v1Prefix/quality/alerts/$id/read'; // PATCH

  // Company manager — read
  static const String managerSummary = '$v1Prefix/manager/summary';
  static const String managerDailyReport =
      '$v1Prefix/manager/daily-report'; // ?date=YYYY-MM-DD
  static const String managerTrends = '$v1Prefix/manager/trends'; // ?days=7

  // Company manager — operational data entry (the only write API in v1.0)
  static const String managerProductionEntry = '$v1Prefix/manager/production';
  static const String managerWasteEntry = '$v1Prefix/manager/waste';
  static const String managerCostsEntry = '$v1Prefix/manager/costs';
  static const String managerRevenueEntry = '$v1Prefix/manager/revenue';

  // CV / Ingest — receives inspection records (optionally with image via
  // multipart). Per the backend guide the mobile app must NOT call this
  // without an approved inference path: the endpoint records a provided
  // verdict, it does not run the model.
  static const String ingestInspection = '$v1Prefix/ingest/inspection';
  static const String ingestInspectionsBatch =
      '$v1Prefix/ingest/inspections/batch';

  // Internal — BI/Agent surfaces (overview, filtered queries, agent logs).
  static const String internalOverview = '$v1Prefix/internal/overview';
  static const String internalQueryInspections =
      '$v1Prefix/internal/query/inspections';
  static const String internalQueryStats = '$v1Prefix/internal/query/stats';
  static const String internalAgentLog = '$v1Prefix/internal/agent/log';
  static const String internalAgentLogs = '$v1Prefix/internal/agent/logs';

  // ── Extended integration endpoints ───────────────────────────────────────
  static const String authLogin = '$v1Prefix/auth/login';
  static const String inspectionsCreate = '$v1Prefix/ingest/analyze';
  static const String videoAnalysisCreate = '$v1Prefix/ingest/analyze-video';
  static String videoJobStatus(String jobId) =>
      '$v1Prefix/ingest/video-jobs/${Uri.encodeComponent(jobId)}';
  static const String inspectionsList = '/inspections';
  static String inspectionById(String id) => '/inspections/$id';
  static const String analyticsExecutiveSummary =
      '/analytics/executive-summary';
  static const String agentAsk = '$v1Prefix/internal/agent/ask';
  static String batchDetails(String id) => '/batches/$id';
  static const String liveInspectionsFeed = '/live/inspections';

  // ── Off-limits to mobile (documented API boundary) ───────────────────────
  // Raw /api/ingest/inspection records provided verdicts; mobile uses only the
  // approved AI-backed /analyze and /analyze-video routes. /api/internal/*
  // serves BI/Agent internals — see INTEGRATION_BINDINGS.md for allowed reads.
}
