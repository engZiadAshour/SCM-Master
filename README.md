# FreshGuard AI — Mobile Application

**Version:** v0.9.2+12 &nbsp;·&nbsp; `flutter analyze` clean &nbsp;·&nbsp; 26/26 tests passing &nbsp;·&nbsp; Release APK built (59.5 MB)

An AI-powered quality monitoring system for agricultural products. The Flutter app is the sole user interface — it communicates exclusively with the Backend and never connects directly to the database, AI model, or hardware.

---

## How It Works

```
User captures image / video
        ↓
Backend receives CV result and stores it
        ↓
Suspected items → alert → human review → decision
        ↓
Management logs production, waste, costs, revenue
        ↓
KPI dashboard and reports
```

### Core Data Rule

> **Suspicion ≠ Rejection ≠ Waste** — three entirely separate states.
>
> `confidence` is the model's confidence in its own classification — **not** a food-safety probability.
> Financial loss is calculated only from officially recorded waste, never from AI predictions alone.

---

## User Roles

| Role | Screens |
|---|---|
| **Inspector** | New inspection (image / video / live) + inspection history |
| **Quality Manager** | Pending reviews + alerts + decision log + inspection history |
| **Company Manager** | Analytics + production + waste + financial summary + AI assistant + history |

---

## Getting Started

### Requirements
- Flutter SDK compatible with `pubspec.yaml` (Dart SDK `>=3.3.0 <4.0.0`)
- Android SDK or Xcode for building

### Demo mode (default)
```bash
flutter pub get
flutter run
```
All figures in demo mode are illustrative only and do not represent real data.

### Connect to a real server
```bash
flutter run \
  --dart-define=USE_MOCK_DATA=false \
  --dart-define=API_BASE_URL=http://<PC-IP>:3000
```

- Use the Backend machine's LAN IP — **never `localhost` from a physical device**.
- The phone and server must be on the same Wi-Fi network.
- The server currently runs over HTTP (no TLS) — trusted local network only.
- Android Emulator: use `10.0.2.2` to reach the host machine.

### Pre-build checks
```bash
flutter pub get
dart format lib
flutter analyze --fatal-infos
flutter test
flutter build apk --release --dart-define=USE_MOCK_DATA=true
```

---

## Architecture

```
lib/
├── core/
│   ├── config/        # AppConfig — capability flags (supports*)
│   ├── network/       # ApiClient (Dio) · ApiEndpoints · ApiEnvelope · WebSocket
│   ├── storage/       # SessionStorage (Secure) · LocalDraftsDatabase (SQLite)
│   ├── services/      # SyncManager · SyncBootstrap · ReportExport
│   ├── theme/         # AppTheme · AppPreferences (theme/locale persisted)
│   ├── utils/         # ImagePreValidator · VideoPreValidator
│   └── widgets/       # AppScaffold · StatCard · SectionTitle · InAppNotifier
└── features/
    ├── auth/           # Login · AuthRepository · AuthSession
    ├── inspection/     # Full flow: image + video + live + offline drafts + polling
    ├── quality/        # Pending reviews · alerts · decision log · batch details
    ├── management/     # Production · analytics · waste · financial · AI assistant
    ├── home/           # Role-aware dashboard (3 variants)
    ├── profile/        # Profile and settings
    └── about/          # About screen + team roster
```

**Pattern:** Feature-First MVVM · Provider · GoRouter · Dio

### Capability Flags

Every feature not yet provided by the Backend has a `flag` in `AppConfig` set to `false`. The UI shows an honest message instead of calling a missing endpoint. Enabling a feature later requires only updating the route constant in `ApiEndpoints` and flipping the flag — no screen rewrites needed.

---

## Backend Integration Status

### Live endpoints (Backend v1.0)

| Screen | Endpoint |
|---|---|
| Inspection history | `GET /api/supervisor/inspections?limit=100` |
| Inspection details | `GET /api/quality/inspections/:id` |
| Pending reviews | `GET /api/quality/needs-review?limit=100&offset=0` |
| Quality alerts | `GET /api/quality/alerts` |
| Mark alert read | `PATCH /api/quality/alerts/:id/read` |
| Executive summary | `GET /api/manager/summary` |
| Health check | `GET /health` |

### Gated — waiting on Backend

| Feature | Reason |
|---|---|
| Real login | No Auth in v1.0 |
| Image upload for analysis | `/api/ingest/inspection` records a provided verdict — does not run the model |
| Human review decision (accept/reject) | No Review API in v1.0 |
| AI assistant (generative) | No generation engine — only logs exist |
| Batch details by ID | No batch-by-id endpoint in v1.0 |
| Video analysis | No Mobile Video API |

---

## Design System

**Visual direction:** Industrial Agri-Tech — calm, trustworthy, field-ready, data-first.

| Token | Hex | Usage |
|---|---|---|
| Deep Forest | `#103E30` | Brand areas, strong headers |
| Action Emerald | `#145C43` | Primary actions, positive quality status |
| Mint Surface | `#E7F2EB` | Positive cards and soft backgrounds |
| App Background | `#F5F7F4` | Main page background |
| Warning Amber | `#93600D` | Pending review, suspected quality |
| Danger Coral | `#B74438` | Rejection, critical errors |

**Target font:** Cairo or Noto Sans Arabic — add licensed TTF/OTF files to `assets/fonts/` and declare them in `pubspec.yaml` before final release.

---

## Mobile Team

| # | Member | Specialization |
|---|---|---|
| 1 | Moamen Ahmed Abdelhamid Ibrahim | Team Lead & System Integration |
| 2 | Hanaa Tarek | System Analysis & Documentation |
| 3 | Mennallah Shady | UI/UX Coordination |
| 4 | Ibrahim Adham | Flutter Architecture & Core |
| 5 | Yomna Ayman | Authentication & User Management |
| 6 | Ahmed Adel | Inspection & Camera Module |
| 7 | Ahmed Mohamed Hassan | Quality Control & History |
| 8 | Roa Abdelwahab | Dashboard & Reports |
| 9 | Rawda Hossam | AI Assistant & Notifications |

---

## Key Dependencies

| Package | Purpose |
|---|---|
| `provider ^6.1.2` | State management |
| `go_router ^14.8.1` | Navigation |
| `dio ^5.8.0` | HTTP client |
| `flutter_secure_storage ^9.2.4` | Session storage |
| `sqflite ^2.4.2` | Offline drafts |
| `camera ^0.11.0+2` | Live camera inspection |
| `video_player ^2.9.2` | Video preview |
| `fl_chart ^0.70.2` | Charts |
| `web_socket_channel ^3.0.3` | Live feed |
| `image_picker ^1.1.2` | Image / video selection |

---

## Platform Notes

- `minSdk = 23` required by `camera_android_camerax`
- `READ_MEDIA_VIDEO` permission added for Android 13+
- `usesCleartextTraffic = true` for HTTP connection to local server

---

*For cross-team integration details and open decisions, see `TEAM_COORDINATION.md`.*
