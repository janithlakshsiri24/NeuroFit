# NeuroFit System Architecture and Workflow

**Audit date:** 15 December 2026
**Scope:** inspected current source, templates, app/platform files, backend, databases, tests and the local workspace. “Implemented” describes code presence; it does not imply real-device, provider-console or production deployment verification.

## A. Project overview

NeuroFit is a Flutter mobile fitness-coaching prototype. It provides Firebase sign-in, an offline demo path, health-based readiness scoring, adaptive daily/weekly training, workout logging, local progress/history, camera-based form cues, optional video guidance and account privacy controls. The backend adds authenticated profile/workout/readiness access, operation sync and optional services.

The readiness engine is a tiered heuristic, not a trained or clinically validated model. The vision module uses 2D pose proxies, not clinical biomechanical measurement. Treat both as fitness coaching aids, not medical advice.

## B. Technology stack and architecture

| Layer | Implementation |
| --- | --- |
| Mobile client | Flutter/Dart; Provider; Android, iOS, web and Windows scaffolds |
| Identity | Firebase Auth for email/password, Google, Apple, Facebook; optional WebAuthn/passkeys through FastAPI; explicit local Offline Demo |
| Health/vision | Android Health Connect; camera plugin and Google ML Kit pose detection |
| Local storage | SQLite (`sqflite`) for training operations and legacy workout/readiness; SharedPreferences for profiles/preferences and fallback storage |
| API | FastAPI/Pydantic on Uvicorn |
| Relational storage | PostgreSQL profile table |
| Document storage | MongoDB workout/readiness history, training operation log, consent/passkeys and related collections |
| Optional services | YouTube Data API v3 and configured OpenAI-compatible coach endpoint |
| Local orchestration | Docker Compose for PostgreSQL, MongoDB and FastAPI; Node gateway is retired |

```mermaid
flowchart LR
  UI[Flutter UI] --> PR[Provider state]
  PR --> SV[Services / domain rules]
  SV --> LOCAL[(SQLite / SharedPreferences)]
  HC[Android Health Connect] --> SV
  CAMERA[Camera + ML Kit] --> SV
  SV -->|Firebase bearer token when signed in| API[FastAPI]
  API --> AUTH[Firebase Admin verification]
  API --> PG[(PostgreSQL profiles)]
  API --> MG[(MongoDB history / operations)]
  API --> YT[YouTube API]
  API -. optional .-> COACH[Configured coach endpoint]
```

## C. Complete system workflow

### Startup to shutdown

1. `neurofit_app/lib/main.dart` binds Flutter, attempts Firebase initialization, and creates app providers. Initialization failure is caught so the offline demo can still run.
2. `NeuroFitApp` in `lib/app.dart` applies the dark theme and enters the session gate.
3. Firebase Auth session restoration routes authenticated users through onboarding/home; account-required routes are guarded. Offline Demo uses a local profile and does not create a Firebase account.
4. Providers initialize services/stores as screens need them. `TrainingStore` opens its local SQLite operation log and loads that user's operations.
5. On process exit Flutter disposes providers; `TrainingStore.dispose()` cancels pending sync retry timers. FastAPI shutdown closes PostgreSQL and MongoDB pools.

### Authentication and authorization

- Client authentication is delegated to Firebase Auth. Email/password, Google, Apple and Facebook methods are implemented in `neurofit_app/lib/services/auth_service.dart`; Facebook account linking preserves the current UID. Passkey login obtains a WebAuthn challenge, verifies it through FastAPI and exchanges a Firebase custom token.
- Protected Flutter API calls send Firebase ID tokens in the `Authorization: Bearer` header. The shared FastAPI `identity` dependency verifies tokens with Firebase Admin and checks revocation.
- Server authorization also checks resource ownership against the verified Firebase UID for profiles, history, workout writes, readiness writes and sync operations. Admin activity additionally checks `ADMIN_UIDS`.
- Offline Demo is local-only; it is not a server-authenticated account.

### Readiness flow

1. User grants Health Connect processing consent in Privacy controls.
2. `HealthProvider` checks consent and Android availability; it requests read permissions for heart rate, resting heart rate, HRV RMSSD and sleep-asleep intervals.
3. `HealthConnectService` aggregates the preceding 24-hour window. It calculates averages for measured heart rate/RHR and sums sleep intervals; stress remains `null` because no source is wired.
4. `calculateLocalReadiness` / backend `ReadinessEngine` score only measured HRV, sleep and optional stress. Resting HR applies an adjustment if present. Missing signals are returned in `signals_used` / `signals_missing`; no scored component yields no numeric score.
5. An authenticated API call checks server-side health-data consent and a per-account limit, computes the same heuristic and persists the saved score in MongoDB. If the API is unavailable, the app calculates locally and saves to the device store.
6. The daily plan uses readiness to select an intensity. The weekly recalibrator evaluates recent scores and completed training load; it changes only unfinished future routines, records its explanation, and preserves completed sessions.

The window can include stale sleep data; readiness is not validated against a labelled physiological dataset. Current source provides Android Health Connect only.

### Vision-coach flow

1. The Vision HUD requests camera access and creates the camera/ML Kit pose pipeline.
2. Frames are throttled by the 100 ms `FrameThrottle` (10 FPS target). `PoseFrameGeometry` normalizes landmarks for rotated frames.
3. `PoseAnalyzer` applies per-joint visibility rules and view-gated 2D proxies: squat frontal knee tracking and hip-angle depth, push-up arm flare, plank sag/pike and lunge cues. `RepCounter` supports squat and push-up.
4. The provider publishes rep/cue state to `vision_coach_hud.dart`; form events can be written into the training operation history.

Tests cover pure calculations and lifecycle behaviors; no physical camera/device, mirroring, lighting, inference speed or labelled clip validation was run in this audit.

### Workout logging, offline operations and history

- Workout screens/providers use local routines/catalog data, keep a session logger and offer offline fallbacks when the recommendation API is unavailable.
- `TrainingStore` appends immutable edits to SQLite, projects entities, detects same-field conflicts, stores sync status and retries network failures with bounded delays. Sync sends batches (up to 500 operations) to `/api/training/sync`; MongoDB scopes operation IDs by verified UID. Pull uses an ObjectId cursor.
- `recalibrateWeeklyPlan()` is a pure rule function. It preserves completed sessions and attaches reasons to unfinished routine changes.
- A legacy `WorkoutSessionStore` still stores workout/readiness payloads and mirrors older APIs. `WorkoutProvider` imports legacy workouts into `TrainingStore`; Progress reads training operations for sessions but readiness still comes from the legacy store/live provider. Canonical history migration is incomplete.

### Privacy workflow

The profile Privacy screen controls health-data consent, exports cloud and local account data, and offers account deletion. Cloud consent is stored in MongoDB and local preferences. Account deletion removes records across stores before deleting the Firebase account; the multi-store operation is not one atomic transaction. A retry path exists when Firebase deletion fails after data removal. Local SQLite/SharedPreferences content is not encrypted by application code.

## D. Frontend/backend communication and API map

Flutter's base API URL is `NEUROFIT_API_BASE_URL` in `lib/config/constants.dart`, defaulting to the Android emulator host. `ApiService` and `TrainingStore.request()` serialize JSON, attach bearer tokens when authenticated, apply request timeouts, and translate HTTP error responses for the app.

| API routes | Purpose | Authentication/validation |
| --- | --- | --- |
| `GET /health` | API and DB connection state | Operational status only |
| `GET /api/workout/recommend`, `/exercises` | Daily plan recommendation and catalog | Public read handlers |
| `POST /api/workout/session`, `PUT /api/workout/session/{id}` | Save/update workout sessions | Firebase token; owner UID and session ID checked |
| `POST /api/readiness/calculate` | Calculate readiness without persisting | Firebase token, consent gate and rate limit |
| `GET /api/readiness/score` | Query-compatible readiness calculation | Firebase token, consent gate and rate limit; query values may leak into logs, so prefer POST |
| `POST /api/readiness/score` | Calculate and persist readiness | Firebase token; owner enforced from token, consent gate, rate limit |
| `/api/users/profile`, `/{uid}/profile`, `/{uid}/history`, `/{uid}/progress` | Profile and user history | Firebase token; UID ownership checked; history pagination bounded |
| `/api/users/me/privacy-consent` | Read/update health processing consent | Firebase token; policy version checked |
| `/api/users/me/export`, `DELETE /api/users/me` | Export/delete account data | Firebase token and account ownership |
| `/api/training/sync` | Push/pull append-only operations | Firebase token; batch/field constraints and UID-scoped idempotency |
| `/api/training/admin` | Admin audit/activity view | Firebase token plus UID allowlist |
| `/api/training/coach`, `/coach/chat` | Optional AI routine/chat service | Firebase token; in-memory per-process chat quota |
| `POST /api/form/analyze` | Rule-based form result from angles | Internal shared token, constant-time comparison; no app caller found |
| `/api/passkeys/configuration`, `/register/*`, `/login/*` | WebAuthn ceremonies | Registration requires Firebase auth; passkey login verifies challenge and signs into Firebase |
| `GET /api/guidance/videos` | Cached YouTube search/fallback | Public endpoint with bounded query; process-local throttle/cache |

FastAPI uses Pydantic request models and database availability checks on most data operations. PostgreSQL uses parameterized SQL. CORS allows an explicit set of local origins unless `CORS_ORIGINS` is configured. TLS is not terminated in FastAPI; public deployment must use HTTPS ingress and restrictive CORS.

## E. Database workflow and schema

### PostgreSQL

`backend/database/postgres/init.sql` creates only the `users` table and email index. It stores Firebase UID, profile/onboarding fields and timestamps. `PostgreSQL.connect()` initializes this idempotent SQL during FastAPI startup. No versioned migration tool was found.

### MongoDB

Application collections include:

- `workout_sessions` — session history, indexed by owner and start time.
- `readiness_scores` — daily scores, indexed by UID/date.
- `training_operations` — append-only training edits and sync cursor data.
- `training_audit` — training/admin/passkey event records.
- `privacy_consents` — policy version and health consent per UID.
- `readiness_rate_limits` — expiring per-user readiness request counters.
- `passkey_credentials`, `passkey_challenges` — WebAuthn public credentials, counters and expiring one-time challenges.
- `tutorial_assignments` — saved YouTube tutorial search results.

MongoDB indices are created by the JS initializer and application startup/routes. Production backup/restore, network security, retention and managed encryption must be configured outside this repository.

### Local persistence

`TrainingStore` creates SQLite `edits(uid,id,payload,synced)` rows. `WorkoutSessionStore` creates SQLite workout/readiness tables on supported mobile platforms and has a SharedPreferences fallback. Profile cache, consent flags, cursor and user preferences are also in SharedPreferences. No application-level encryption layer was found.

## F. Modules, files and dependency responsibilities

### Flutter (`neurofit_app/`)

| Module | Responsibility |
| --- | --- |
| `lib/main.dart`, `app.dart` | Firebase bootstrap, Provider setup, dark theme and route shell |
| `lib/config/` | App routes, API defaults, existing theme constants |
| `lib/models/` | User, biometric, readiness, exercise, plan and session models |
| `lib/providers/` | Auth, Health Connect/readiness, training/workout, vision and habit state |
| `lib/screens/auth`, `onboarding` | Login/register/session gate/welcome flows |
| `lib/screens/readiness_hub_screen.dart` | Readiness provenance, adaptive-session card |
| `lib/screens/vision_coach_hud.dart` | Camera HUD and posture feedback UI |
| `lib/screens/workout_logger_screen.dart`, `lib/screens/workout/` | Active logger, exercise details/guidance, timers and video player |
| `lib/screens/progress_screen.dart`, `calendar/`, `profile/`, `coach/` | Analytics/history, schedule, account/privacy and AI coach UI |
| `lib/services/auth_service.dart`, `api_service.dart` | Firebase identity/provider flows and REST calls |
| `lib/services/health_connect_service.dart` | Android Health Connect permissions, readings and local fallback |
| `lib/services/mediapipe_service.dart`, `pose_analysis.dart` | ML Kit pose integration and pure geometry/rule engine |
| `lib/services/workout_session_store.dart` | Legacy local workouts/readiness and API mirror |
| `lib/training/training_store.dart` | Operation-based SQLite store, conflict projection and sync |
| `lib/training/weekly_plan_recalibration.dart` | Weekly adaptive plan calculations and explanations |
| `lib/training/workout_session_adapter.dart` | Legacy session conversion/import |
| `lib/utils/readiness_calculator.dart` | Dart readiness score, aligned to backend |
| `assets/`, `lib/services/catalog/` | Local exercise data and app media |
| `android/`, `ios/`, `web/`, `windows/` | Platform project/build settings |
| `test/`, `integration_test/` | Flutter unit/widget and smoke-flow tests |

Android package ID and iOS bundle ID still use example `com.example...` names; they must be replaced consistently with Firebase, Facebook/Apple/Google provider and signing configuration before release. Flutter iOS Health Connect support is not implemented; Health Connect service explicitly returns unavailable outside Android.

### Backend (`backend/`)

| Module | Responsibility |
| --- | --- |
| `fastapi/main.py` | CORS, router registration, startup/shutdown DB lifecycle |
| `fastapi/app/routers/` | HTTP transport: user, workout, readiness, training, form, guidance, passkeys |
| `fastapi/app/services/` | Readiness, form, workout rules and rate limits |
| `fastapi/app/models/` | Pydantic request/response schema validation |
| `fastapi/app/database/` | PostgreSQL and MongoDB connection/persistence wrappers |
| `fastapi/tests/` | Python `unittest` suites for rules/auth/ownership/sync/history |
| `fastapi/tools/generate_readiness_cases.py` | Generate parity fixture cases |
| `fastapi/assign_tutorials.py` | Batch video assignments using root `video_library/` |
| `docker-compose.yml` | Local database/API stack; forwards configured optional backend variables |
| `node/` | Retired stub; not part of active runtime |

`training.py` currently provides both a training router and the shared Firebase `identity` helper imported by several other routers. This works but can be separated into a dedicated auth dependency module in a future contained refactor.

## G. External integration register

| Integration | Where | Current state/limits |
| --- | --- | --- |
| Firebase Auth | Flutter auth service, generated Firebase options, Android config; Admin token checks on FastAPI | Client setup exists; console screenshots showed Email/Google/Facebook enabled; not all platform login paths re-tested |
| Facebook Login | Flutter provider + native app identifiers; App Secret belongs in Firebase Console | User hasn't completed real-account test; App Secret not in repository |
| Apple Login | Firebase `apple.com` provider code | Provider-side credentials and device login not verified |
| Android Health Connect | Health service and permissions | Android-only; HR, RHR, HRV and sleep; stress source absent |
| Camera/ML Kit Pose | Camera service, MediaPipe/pose analyzer | Unit logic tested; real device not verified |
| YouTube | Backend guidance router, Flutter embedded player, assignment script | Optional server key; empty/not-configured fallback; quota-limited third-party calls |
| AI Coach | Backend training router | Optional OpenAI-compatible endpoint and server credential; not tested against live provider |
| MongoDB/PostgreSQL | DB wrappers, Docker Compose | Compose structure validates; live DB connection not tested in this audit |

No payment gateway, cloud storage, object upload route or WebSocket client integration was found. The Node package returns a retired message and is not used by Flutter.

## H. Installation, execution, testing and troubleshooting

### Prerequisites

- Flutter SDK compatible with Dart SDK constraint in `neurofit_app/pubspec.yaml` (Dart 3.x).
- Android Studio/Android SDK for Android builds; Android NDK `28.2.13676358` is pinned for the plugin set.
- Python version compatible with `backend/fastapi/requirements.txt` (Docker image is Python 3.12).
- PostgreSQL and MongoDB for backend features; Docker Desktop is optional for local databases.
- Firebase project/provider setup for cloud sign-in/API authorization. Offline Demo does not require Firebase or backend.

### Run Flutter app

```powershell
cd neurofit_app
flutter pub get
flutter run
```

For the Android emulator, default API URL is `http://10.0.2.2:8000/api`. To point elsewhere:

```powershell
flutter run --dart-define=NEUROFIT_API_BASE_URL=https://YOUR_API_HOST/api
```

Use the app's **Continue in Offline Demo** option for local-only evaluation.

### Run FastAPI natively

Start PostgreSQL/MongoDB and set environment variables in the FastAPI process. Example command pattern (do not place real credentials in shell history or source):

```powershell
cd backend/fastapi
python -m pip install -r requirements.txt
$env:POSTGRES_DSN = Read-Host "Enter private PostgreSQL connection string"
$env:MONGODB_URI = Read-Host "Enter MongoDB connection string"
$env:FIREBASE_PROJECT_ID = Read-Host "Enter Firebase project ID"
python -m uvicorn main:app --host 127.0.0.1 --port 8000
```

For auth routes, configure Firebase Admin project setup. Set only required optional integrations. This backend does not load `.env` files itself.

### Run with Docker Compose

From `backend/`, copy `.env.example` to `.env`, replace the local database password, set `POSTGRES_DSN` to the Compose host `postgres`, then run:

```powershell
docker compose up --build
```

Set optional variables from `fastapi/training.env.example` in the Compose `.env` when needed. A Firebase Admin key file must be mounted into the container and `GOOGLE_APPLICATION_CREDENTIALS` must point to its in-container path; the repository does not include the private file.

### Tests and checks

```powershell
# from neurofit_app/
flutter analyze
flutter test
flutter build apk --debug

# from backend/fastapi/
python -m unittest discover -s tests -v
```

Audit run on this workspace: Flutter analysis completed with **0 errors, 0 warnings, 73 info lints**; Flutter tests **55/55 passed**; backend `unittest` **27/27 passed**; Docker Compose config validation passed; Android debug APK built successfully after updating the project NDK. The build emitted Java/deprecation warnings from third-party Android dependencies. No emulator/device login, real camera, database connectivity, live third-party API call, production release build, penetration test or dependency vulnerability scan was performed.

### Common issues

- **Firebase sign-in unavailable:** verify Firebase project/app registration, enabled provider, Android SHA fingerprints and platform client config.
- **Passkey unavailable:** configure RP ID/origins, domain/asset links, Firebase project ID and a backend-visible Firebase Admin signing credential.
- **No readiness score:** check Android Health Connect availability/permissions, recorded data and consent; missing signals are reported, not synthesized.
- **YouTube not configured:** set/restrict `YOUTUBE_API_KEY` on backend; if absent the API returns fallback search results/status.
- **DB startup fails:** ensure DSNs match native host vs Compose service host and both DB services are reachable.
- **Gradle/NDK build issues:** use the NDK version pinned in `android/app/build.gradle` and install Android SDK components through Android Studio.

## I. Deployment architecture and operational limits

The only checked-in deployment orchestration is a local Docker Compose stack for PostgreSQL, MongoDB and FastAPI. Flutter has Android/iOS/web/Windows project folders but no store-ready release signing setup. No CI pipeline, production orchestrator, managed secrets, backup/restore scripts, migration framework, distributed rate limiter, monitoring/alerting or production ingress configuration was found.

Production deployment needs HTTPS termination, strict CORS, private database networks, managed credentials/rotation, backups, observability, release signing and device/provider verification. Compose's backend container listens on `0.0.0.0` internally; do not expose it publicly without a trusted TLS/authenticated ingress.

## J. Security review and remaining work

### Controls found

- Firebase token verification and per-user ownership checks on user-data routes.
- Parameterized PostgreSQL queries and Pydantic input schemas.
- Explicit CORS allowlist defaults; configurable deployment allowlist.
- Readiness endpoints check consent and use Mongo-backed per-account request limits.
- Form internal token uses constant-time comparison and fails closed when unset.
- Training sync scopes event IDs by Firebase UID and bounds batch/operation size.
- Privacy consent, export and account deletion flows exist.
- `.gitignore` excludes `.env`, service-account JSON, signing keystores, generated caches/build and the local `Extra/` archive.

### Gaps found

1. SQLite/SharedPreferences personal/biometric data is not encrypted by application code.
2. `/api/guidance/videos` is unauthenticated with process-local throttle/cache; quota abuse protections are limited.
3. Coach rate limit is in-memory and does not coordinate across workers/restarts.
4. `/api/form/analyze` uses shared-token rather than Firebase identity and is not used by Flutter.
5. GET readiness compatibility route sends measurements in query strings; prefer POST and deprecate GET after consumer review.
6. Legacy and operation-based workout/readiness storage coexist; finish canonical history migration before retiring legacy paths.
7. App identifiers remain `com.example...`; provider/signing alignment is required before release.
8. Release Gradle config currently signs with debug key; production signing is not configured.
9. Readiness, camera cues and cross-device/platform behavior lack labelled/device validation.
10. Production TLS, deployment secrets, backups, distributed quotas, monitoring and dependency vulnerability status remain unverified.

No findings above are a claim of a full penetration test or production security certification.

## K. Project structure and cleanup log

### Active source layout

```text
NeuroFit/
├── backend/                 FastAPI, database setup and tests
├── neurofit_app/             Flutter application, platform projects, assets and tests
├── video_library/            Tutorial manifest used by assignment tooling
├── Extra/                    Local archive for verified non-runtime/reference/generated items; ignored by Git
├── 01_CREDENTIALS_AND_API_KEYS.md
├── 02_SYSTEM_ARCHITECTURE_AND_WORKFLOW.md
├── .gitignore
├── README.md
├── ENV_SETUP.md
└── TRAINING_IMPLEMENTATION.md
```

Detailed module responsibilities are in section F. The app's source folders are organized under `neurofit_app/lib/{config,models,providers,screens,services,theme,training,utils,widgets}`. Backend source is in `backend/fastapi/app/{database,models,routers,services}`. Tests remain beside their relevant Flutter/backend project.

### Verified items moved into `Extra/`

The following verified non-runtime, retired, reference or generated items were moved into `Extra/`; paths retain their original relative hierarchy:

```text
Proposal.pdf -> Extra/Proposal.pdf
Proposal.pdf.txt -> Extra/Proposal.pdf.txt
Interim Report_E248337.pdf -> Extra/Interim Report_E248337.pdf
Interim Report_E248337.pdf.txt -> Extra/Interim Report_E248337.pdf.txt
Interim Report_E248337.docx -> Extra/Interim Report_E248337.docx
Important Code Snippets/ -> Extra/Important Code Snippets/
UIs/ -> Extra/UIs/
reference_frames/ -> Extra/reference_frames/
wireframes/ -> Extra/wireframes/
Workouts Videos/ -> Extra/Workouts Videos/
test_pyramid.jpg -> Extra/test_pyramid.jpg
backend/node/ -> Extra/backend/node/ (retired stub and its local dependencies)
neurofit_app/build/ -> Extra/neurofit_app/build/ (generated build output)
neurofit_app/build/ -> Extra/neurofit_app/build_after_final_verification/ (fresh output from final debug build; existing archive was preserved)
neurofit_app/ios/Flutter/ephemeral/ -> Extra/neurofit_app/ios/Flutter/ephemeral/ (generated Flutter intermediates)
docs/ -> Extra/docs/ (empty directory left by the earlier documentation layout)
```

No file is permanently deleted. The archive contents stay local and are ignored by Git to avoid publishing academic reports, large media and generated build artifacts; only `Extra/.gitkeep` is tracked so the required folder exists in a clone.

Security configuration scan: no populated `.env` file or private credential file was found. Pattern matches were limited to Firebase Android/iOS client configuration, which contains public client identifiers by design; this is not a secret-management scanner or penetration test. Compiled Android dependency files in the archived build include class names containing `PrivateKey`, not private key material.

### Retained for manual review

- `.github/modernize/java-upgrade/` contains local tool-hook scripts; retained because it may be developer tooling.
- `neurofit_app/run_err.txt` / `run_log.txt`, if present, are ignored diagnostics and were not moved because their content may contain sensitive runtime details.
- `workout_guides/` and `workout_lists/` remain active because backend tutorial assignment and video manifest tooling read them.
- `video_library/` remains active because assignment scripts read and write its manifests/checkpoint.
- `neurofit_app/.dart_tool/` was retained because it contains local tool/browser state; it is generated but not safely classifiable as disposable user data.
- `.video-tools/` remains in place as an empty local tooling directory; its purpose is not established by current contents.
- Any folder whose role is unclear stays where it is until the owner identifies it.

## L. Development guidelines

1. Add UI in `neurofit_app/lib/screens/`, reusable state in `providers/`, service/platform access in `services/`, and training-domain behavior in `training/`.
2. Add backend HTTP endpoints under `backend/fastapi/app/routers/`, domain logic under `services/`, schemas under `models/`, and DB queries through `database/`.
3. Require Firebase identity and verify UID ownership on every user-owned API resource.
4. Add env variable names/placeholders to the existing templates and update the credential reference; never commit filled secrets.
5. Add Flutter tests in `neurofit_app/test/`, backend tests under `backend/fastapi/tests/`, then run relevant tests and static checks.
6. Complete training-store migration with parity/conflict tests before removing legacy stores.
7. Treat readiness and pose rules as heuristics until validated on labelled data and devices.
8. Keep deployment TLS, secret manager, backup and monitoring configuration outside the client app.
