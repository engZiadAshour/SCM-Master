/// Central catalog of every backend route the mobile app may call.
///
/// Two groups are kept deliberately separate:
///
///  **Group A — Backend v1.0 (frozen, confirmed by the backend team report).**
///   Read-only supervisor/quality/manager endpoints plus operational data
///   entry. Base URL has NO `/api/v1` suffix: `http://<SERVER-IP>:3000`.
///
///  **Group B — Proposed contract** (`BACKEND_API_CONTRACT.md`). Not shipped
///   in v1.0 (no auth, no image upload, no review decision, no agent, no
///   batch detail, no WebSocket). Routes stay listed here so that when the
///   backend team ships them, binding is a one-line constant change plus
///   flipping the matching `AppConfig.supports*` flag.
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

  // ── Group B — proposed contract (future backend) ─────────────────────────

  // ── Group B — proposed contract (future backend) ─────────────────────────
  static const String authLogin = '/auth/login';
  static const String inspectionsCreate = '/inspections';
  static const String inspectionsList = '/inspections';
  static String inspectionById(String id) => '/inspections/$id';
  static String inspectionReview(String id) => '/inspections/$id/review';
  static const String analyticsExecutiveSummary =
      '/analytics/executive-summary';
  static const String agentAsk = '/agent/ask';
  static String batchDetails(String id) => '/batches/$id';
  static const String liveInspectionsFeed = '/live/inspections';

  // ── Off-limits to mobile (documented API boundary) ───────────────────────
  // /api/ingest/* records provided verdicts (mobile must not call it without
  // an approved inference path). /api/internal/* serves BI/Agent internals —
  // see INTEGRATION_BINDINGS.md for which internal reads are allowed.
}
