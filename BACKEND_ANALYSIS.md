# BACKEND_ANALYSIS

## 1. Stack summary

| Layer | Actual implementation |
|---|---|
| Mobile app | Flutter / Dart (`neurofit_app/`; Dart constraint `>=3.0.0 <4.0.0`). Material `MaterialApp`, named routes, `provider` `ChangeNotifier` state. Main startup is `lib/main.dart`; app routing/theme are in `lib/app.dart` and `lib/config/routes.dart`. |
| Mobile UI / device APIs | Camera plugin plus `google_mlkit_pose_detection` for on-device stream-mode pose detection; Health Connect via `health` (Android only in `HealthConnectService`); `video_player` and `youtube_player_iframe`; Firebase Core/Auth and provider sign-in packages. Main dependencies are listed in `neurofit_app/pubspec.yaml:6-38`. |
| Mobile network | `package:http` through `ApiService` and `TrainingStore`. API base is compile-time `NEUROFIT_API_BASE_URL`, default `http://10.0.2.2:8000/api` for Android Emulator (`lib/config/constants.dart:4-7`). `ApiService` uses a 20-second timeout and Firebase bearer token headers (`lib/services/api_service.dart:12-34`). |
| Local persistence | SQLite via `sqflite`: `TrainingStore` stores per-account edit operations in `neurofit_training.db` (`lib/training/training_store.dart:224-266`). SharedPreferences holds cached profiles, device identity, migration flags and sync cursors. The bundled exercise reference JSON is `assets/data/exercises.json` and is loaded by `TrainingStore` (`:268-301`). |
| Backend | Python FastAPI with Pydantic; Uvicorn; async PostgreSQL through `asyncpg`; MongoDB through Motor; Firebase Admin for Firebase ID-token verification; WebAuthn for passkeys; HTTPX for external HTTP services. Dependency versions are in `backend/fastapi/requirements.txt:1-10`. |
| Databases / local infrastructure | PostgreSQL 16 and MongoDB 7 in `backend/docker-compose.yml`; DB startup is health-gated. `backend/database/postgres/init.sql` creates the PostgreSQL `users` table. MongoDB collections and indexes are initialized in `backend/fastapi/app/database/mongodb.py`. |
| External services | Firebase Authentication; Google Health Connect on Android; YouTube Data API v3 through a backend proxy and embedded/player UI; optional OpenAI-compatible coach endpoint (defaults to local Ollama). No network pose stream is configured. |

Application startup initializes Firebase if possible and falls back to the explicit local demo path if Firebase initialization fails (`lib/main.dart`). Providers are created for auth, the canonical training store, Health Connect, workout and vision coaching. `NeuroFitApp` currently forces `ThemeMode.dark` (`lib/app.dart:10-18`).

## 2. Auth & roles

### Authentication flow

- Firebase Auth is the account identity provider. Client code supports email/password, Google, Facebook, Apple, email verification/reset, and passkeys linked to an existing Firebase account (`lib/services/auth_service.dart`). Availability of provider sign-in depends on Firebase and platform configuration; the repository alone does not prove each provider is configured in the deployed Firebase project.
- An explicit local demo identity is created when Firebase is unavailable. It is device-local and is not a Firebase account; `TrainingStore` marks offline/demo identities so they do not attempt remote synchronization (`lib/services/auth_service.dart`, `lib/training/training_store.dart:27-40`).
- The client sends Firebase ID tokens as `Authorization: Bearer <token>`. Backend `identity()` verifies the token with Firebase Admin and checks revocation (`backend/fastapi/app/routers/training.py:39-59`). A missing/invalid token returns 401; missing backend Firebase project configuration can return 503.
- Profile and workout writes also compare the submitted owner ID with the verified Firebase UID (`routers/users.py:21-38`, `routers/workout.py:18-43`). Training operation sync assigns ownership from the verified UID rather than trusting a client UID (`routers/training.py:81-108`).
- Readiness endpoints additionally require the signed-in user's stored health-data processing consent (`routers/readiness.py:16-72`).

### Role matrix

| Role | Capabilities / enforcement |
|---|---|
| Signed-in user | Own profile, workout records, readiness, consent, export/deletion, training sync, coach and guidance. User-specific routes reject a UID that differs from the token. |
| Administrator | The same authenticated identity must also appear in comma-separated `ADMIN_UIDS`; only then does `GET /api/training/admin` return aggregate edit/audit information (`routers/training.py:130-139`). |
| Unauthenticated caller | Can call the workout recommendation/library endpoints and passkey configuration. Passkey login options/verification are intentionally unauthenticated but caller-rate-limited and use short-lived one-time challenges. |
| Internal service caller | `POST /api/form/analyze` uses `X-Internal-Service-Token`, checked with constant-time comparison; this is a service token, not Firebase user auth (`routers/form_analysis.py:16-31`). |

## 3. Entities

| Entity | Key fields | Relations / storage | Statuses / notes |
|---|---|---|---|
| User profile | `id` (Firebase UID), email, display name, age, gender, height/weight, fitness goal, workout days, activity and experience levels, onboarding flag, created/updated timestamps | PostgreSQL `users`; a per-UID SharedPreferences cache is also used on the phone. PostgreSQL has only this application table (`database/postgres/init.sql:1-18`). | No membership/subscription entity or profile-stat aggregate exists in the current schema. |
| Workout plan / exercise | Plan ID/name/description/intensity/duration/exercises/readiness bounds/tags. Exercise ID/name/description/muscle group/difficulty/sets/reps/duration/form tips/category. | Backend `/api/workout/recommend` returns a small generated plan from `WorkoutEngine`; `/api/workout/exercises` returns its static eight-exercise library (`services/workout_engine.py`, `models/workout.py:16-38`). The mobile app has additional built-in plan definitions and a bundled reference catalog. | Intensity is High/Moderate/Low; exercise difficulty is a string. The JSON reference catalog contains 1,324 records (1,318 distinct display names, read-only count from `assets/data/exercises.json`). Vision Coach combines the reference catalog and built-in plan definitions in its registry; the repository's test output has reported 2,247 combined rule entries split into 545 `fullLiveForm`, 74 `tempoRepOnly`, and 1,628 `guidanceOnly`. These are registry entries, not 2,247 rows in one backend table or the JSON file. |
| User routine / plan | Routine name, weekday, split/progression/rest and ordered `item:*` records referencing exercise IDs, sets/reps/rest/mode | Canonical mobile `TrainingStore` operation/entity model in SQLite; changes synchronize to MongoDB `training_operations` through `/api/training/sync`. The AI coach endpoint returns a draft; there is no standalone REST routine CRUD endpoint. | User-created routine records are locally available offline; a remote operation log is synced for signed-in accounts. |
| Workout session | ID, workout plan ID, user ID, start/end time, status, calories, average HR, form-correction count, completed exercises/sets/reps/corrections, notes | Local canonical `session` entity and SQLite edit log; compatibility API storage in MongoDB `workout_sessions`. Backend models and routes are in `models/workout.py:40-63`, `routers/workout.py:18-43`, Mongo methods at `database/mongodb.py:140-158`. | `active`, `completed`, `abandoned`. Backend history is paged. The generic operation log is separate from the legacy/direct workout-session collection. |
| Readiness score | Date/UTC day, nullable 0–100 score, HRV, resting HR, sleep, stress, recovery quality, recommendation, category, `signals_used`, `signals_missing` | Calculated on the phone and/or FastAPI; canonical local `readiness` entity in `TrainingStore`; server history in MongoDB `readiness_scores`, keyed by user and UTC day (`models/readiness.py:5-41`, `database/mongodb.py:70-81,160-175`). | Categories: optimal, moderate, compromised, critical recovery; unavailable when no scorable signals. High-intensity prescription starts at 80; critical safety floor is separately set at 25 in `services/workout_engine.py`. |
| Health/activity samples | HRV (RMSSD), resting/average HR, sleep durations/stages, respiratory rate, active energy; client neutral model also has steps, oxygen, temperature, stress | Read directly from Android Health Connect by `HealthConnectService`; aggregates/trends feed local readiness and charts. There is no general Health Connect raw-sample upload API. Backend `BiometricDataPoint` is a model, not a registered persistence/ingestion route. | Permissions and signal availability are per-signal. Stress currently has no Health Connect source in the client and can be absent. |
| Vision Coach form event | Exercise, issue, correction, severity, timestamp, source, optional workout session ID | Saved as local `form_event` in `TrainingStore`; synced as a generic training operation. No separate persisted server-side “Vision Coach session” resource or session-history REST route exists. | Severity is informational or warning; guidance-only exercises do not claim camera-graded form. |
| Privacy consent | Policy version, `health_data_processing`, updated timestamp | MongoDB `privacy_consents`, keyed by Firebase UID (`routers/users.py:77-110`). | Version mismatch returns 409; readiness calculation is blocked if consent is absent/false. |
| Passkey credential / challenge | UID, credential ID, public key, signature counter; challenge ID, kind, expiry and challenge bytes | MongoDB `passkey_credentials` and `passkey_challenges`; challenge is short-lived and consumed once (`routers/passkeys.py:43-69,89-126`). | Registration is authenticated; login is unauthenticated but rate-limited and WebAuthn-verified. |
| Sync operation / audit event | Operation ID, entity ID, kind, clock, device, fields, base values; audit action/subject/time | MongoDB `training_operations` and `training_audit`; local operation copy in SQLite `edits`. | Operation kinds: `routine`, `session`, `exercise`, `weight`, `settings`, `form_event`. Per-user/idempotent insert; local store detects field conflicts. |
| Tutorial assignment | Search query, exercise, selected video ID, saved time/review flag and cached result | MongoDB `tutorial_assignments` plus a bounded in-process response cache (`routers/guidance.py`). | The tutorial may be absent, unavailable, not configured or ready; player/content availability still depends on YouTube. |

## 4. Endpoint inventory

All paths below are rooted at the configured API base (default `http://10.0.2.2:8000/api`). “Firebase” means a verified Firebase ID-token bearer header. Source file/line references identify the actual route definitions.

| Method | Path | Auth | Purpose / response summary |
|---|---|---|---|
| GET | `/health` | None | Service and PostgreSQL/MongoDB connectivity status (`backend/fastapi/main.py:162-171`). |
| GET | `/workout/recommend?score=0..100` | None | A `WorkoutPlan`; score defaults to 75 if omitted (`routers/workout.py:9-11`). |
| GET | `/workout/exercises` | None | Static backend exercise library; it is not the full mobile catalog (`routers/workout.py:13-15`). |
| POST | `/workout/session` | Firebase; body owner must match UID | Creates/replaces direct Mongo workout session; returns serialized session, 201 for create and 200 for replacement (`routers/workout.py:18-33`). |
| PUT | `/workout/session/{session_id}` | Firebase; owner and path/body IDs checked | Updates direct Mongo session; returns `{"updated": true}` (`routers/workout.py:35-43`). |
| PUT | `/users/profile` | Firebase; `profile.id` must equal UID | Upserts/saves profile in PostgreSQL; returns saved profile (`routers/users.py:21-38`). |
| GET | `/users/{user_id}/profile` | Firebase; path UID must match | Returns that user's PostgreSQL profile or 404 (`routers/users.py:40-50`). |
| GET | `/users/{user_id}/history?offset=0&limit=100` | Firebase; path UID must match | Direct Mongo workout sessions as an array, newest first; no total/next-page envelope (`routers/users.py:52-64`). |
| GET | `/users/{user_id}/progress` | Firebase; path UID must match | Object with direct-store `workouts` and `readiness` histories (`routers/users.py:66-75`). |
| GET | `/users/me/privacy-consent` | Firebase | Policy version, consent boolean and update time (`routers/users.py:77-89`). |
| PUT | `/users/me/privacy-consent` | Firebase | Saves consent; body: `policy_version`, `health_data_processing`; returns saved values (`routers/users.py:91-110`). |
| GET | `/users/me/export` | Firebase | Returns profile plus owned Mongo collection data in `neurofit-account-export` format (`routers/users.py:112-142`). |
| DELETE | `/users/me` | Firebase | Erases owned Mongo/PostgreSQL data and then Firebase user; returns `{"deleted": true}` (`routers/users.py:144-159`). |
| POST | `/readiness/calculate` | Firebase + health consent | Calculates and returns `ReadinessScore`; does not persist history (`routers/readiness.py:16-27`). |
| GET | `/readiness/score?hrv=&resting_hr=&sleep=&stress=` | Firebase + health consent | Calculates and returns a score from bounded query values (`routers/readiness.py:29-41`). |
| POST | `/readiness/score?user_id=` | Firebase + matching optional user ID + health consent | Calculates/upserts one Mongo readiness score for that UID/day and returns it (`routers/readiness.py:43-65`). |
| POST | `/training/sync` | Firebase | Accepts up to 500 validated operation records; response lists accepted IDs (`routers/training.py:67-108`). |
| GET | `/training/sync?after={cursor}` | Firebase | Returns up to 500 user-owned operations plus opaque Mongo cursor and `hasMore` (`routers/training.py:110-123`). |
| GET | `/training/admin` | Firebase + UID in `ADMIN_UIDS` | Limited admin summary: distinct profile IDs, edit count, latest 100 audit events (`routers/training.py:130-139`). |
| POST | `/training/coach` | Firebase + quota | Requests a structured weekly `RoutineDraft` from configured provider; returns `{draft}` and does not persist the routine (`routers/training.py:141-196`). |
| POST | `/training/coach/chat` | Firebase + quota | Chat response `{reply, source}` from configured provider or explicit offline fallback (`routers/training.py:198-278`). |
| GET | `/guidance/videos?exercise=&issue=` | Firebase + rate limit | Video list and YouTube search URL/status; searches/cache assignments on the server (`routers/guidance.py:18-107`). |
| POST | `/form/analyze` | Internal service token | Receives `exercise_name` and `joint_angles`; returns form correction or a generic message (`routers/form_analysis.py:11-35`). It is distinct from the on-device Dart pose evaluator. |
| GET | `/passkeys/configuration` | None | Whether passkeys are configured and RP ID (`routers/passkeys.py:72-75`). |
| POST | `/passkeys/register/options` | Firebase | Generates a WebAuthn registration challenge/options (`routers/passkeys.py:78-87`). |
| POST | `/passkeys/register/verify` | Firebase | Verifies and stores a credential; returns `{registered: true}` (`routers/passkeys.py:89-106`). |
| POST | `/passkeys/login/options` | None + caller rate limit | Generates login options and one-time request ID (`routers/passkeys.py:108-114`). |
| POST | `/passkeys/login/verify` | None + caller rate limit | Verifies WebAuthn assertion and returns Firebase custom token (`routers/passkeys.py:116-120`). |

The Flutter `ApiService` directly calls a subset: workout recommendation/session writes, readiness calculate/save, profile read/write, workout-history paging and privacy routes (`neurofit_app/lib/services/api_service.dart`). `TrainingStore` calls the generic sync and passkey endpoints. Health samples themselves are fetched from the phone OS, not from a backend endpoint.

## 5. Error & pagination shape

### Error shape

FastAPI route errors use a JSON `detail` field. Example for unauthenticated sync:

```json
{"detail": "Sign in to synchronize your training"}
```

Pydantic request validation errors use FastAPI's `{"detail": [...]}` form. Unhandled exceptions are logged server-side and returned as the sanitized `{"detail": "The server could not complete that request"}` (`backend/fastapi/main.py` exception handler). The request guard also returns 400 for malformed `Content-Length` and 413 if the declared body exceeds the configured limit (default 2 MiB).

### Pagination shape

Direct workout history uses `offset` and `limit`; `offset >= 0`, `1 <= limit <= 500`. It returns only an array, sorted newest first, without a total count or continuation token. The client pages at 500 and stops when a page is shorter (`routers/users.py:52-64`, `lib/services/api_service.dart`).

The canonical training operation pull uses an ObjectId cursor, returns no more than 500 rows, and has this shape:

```json
{"operations": [{"id": "…", "entity": "…", "kind": "session", "clock": 1, "device": "…", "fields": {}, "base": {}}], "cursor": "…", "hasMore": false}
```

An invalid cursor returns 400. This operation cursor is separate from the offset-based legacy workout history route (`routers/training.py:110-123`).

## 6. Real-time / push

- No FastAPI WebSocket or SSE route is registered. The frontend's live Vision Coach is a local camera frame stream processed on-device by ML Kit; the evaluator is Dart. Its live pose path does not require a network call (`lib/services/mediapipe_service.dart`, `lib/services/pose_analysis.dart`).
- Workout/readiness history sync is request/response REST polling/manual or app-triggered sync; it is not server push. `TrainingStore` persists local edits and retries sync with backoff (`lib/training/training_store.dart:420-505`).
- Reminder notifications are scheduled locally with `flutter_local_notifications`; no Firebase Cloud Messaging route or server push path is present (`lib/training/training_notifications.dart`).
- YouTube search is an authenticated REST proxy. The tutorial player embeds/plays selected video content separately.

## 7. Business rules for UI

1. **Account and consent:** distinguish Firebase accounts from offline/demo profiles. Show offline/local status when appropriate. Server readiness operations require a saved `health_data_processing=true` consent, otherwise return 403. Make consent and Health Connect permissions understandable and independently revocable.
2. **Readiness:** the score may be unavailable when there are no scorable measurements; do not replace null with zero or a fabricated score. Missing signals are exposed as `signals_used` / `signals_missing`. Bands are Optimal ≥80, Moderate ≥60, Compromised ≥40, Critical Recovery <40. The workout engine has an explicit critical threshold of 25 and high intensity begins at 80 (`backend/fastapi/app/services/readiness_engine.py`, `services/workout_engine.py`; client mirror `lib/models/readiness_score.dart`, `lib/utils/readiness_calculator.dart`).
3. **Training recommendation:** recommendation is based on the supplied readiness score. The backend `GET /workout/recommend` query is bounded 0–100 but defaults to 75; the UI should pass the real score and avoid calling it with a default when score is absent. Backend plan contains duration, exercise list, intensity, thresholds and tags.
4. **Workouts:** preserve routine and session state, completed sets/reps, completion/abandonment, and locally stored changes. `TrainingStore` is the app's canonical event store; operation kinds and conflict semantics are defined in the code. Keep server-backed AI routine drafts clearly in draft/review state until saved by the user.
5. **Exercise capability:** the 2,247 combined Vision Coach registry entries are classified into `fullLiveForm`, `tempoRepOnly`, or `guidanceOnly`. Those tiers are user-facing capability boundaries: do not imply every exercise receives graded camera feedback. The JSON reference asset itself is 1,324 records; built-in plan entries are also registered (`lib/services/pose_analysis.dart:51-105`, test `test/unit/pose_analysis_test.dart:671-707`).
6. **Health data / units:** Health Connect is Android-only in the current implementation. The client requests HRV RMSSD, resting and average HR, sleep stages, respiratory rate and active energy. Data can be absent by permission or source. HRV is milliseconds, heart rate bpm, sleep is converted to hours for readiness, energy is kcal. Stress currently has no Health Connect signal source. Date/day keys for server readiness are UTC; charts may display local dates.
7. **No unsupported profile claims:** there is no plan/membership, usage aggregate, workout summary aggregate, currency or billing model in the backend. Profile stats or membership badges must use actual available data or be omitted/identified as unavailable, not fabricated.
8. **Design-specific camera exception:** the planned app-wide canvas/card style is light with black surfaces and `#E8701A` as its one accent. `vision_coach_hud.dart` must retain a dark camera-overlay surface for legible translucent HUD controls and live cues, even when surrounding screens move to the light palette. Keep overlay text, alerts, controls and camera/loading/error states readable against live footage; do not apply the light card surface across the camera viewport.
9. **API states:** data-backed screens need loading, empty, error and success states; also account for offline/local mode, stale cached data, unavailable health permissions and unavailable YouTube/coach configuration. Never expose raw server exception text as product copy.

## 8. Existing UI inventory

### Startup and navigation

`main.dart` wires Provider state and Firebase; `app.dart` starts at the session gate. `config/routes.dart` names routes for welcome, login/register, onboarding, home, calendar, workout, Vision Coach, AI coach, profile, goals, training and session/privacy/account security. The implemented `NeuroFitShell` has a persistent five-slot floating bar: **[Home] [Workouts] [ + Vision Coach ] [Activity] [Profile]**. Home, Workouts, Activity and Profile are the four selectable destinations; the center `+` opens `/vision-coach` directly as a full-screen camera flow. The redesigned non-camera destinations use the light design-system tokens (`#FFFFFF` canvas, `#111111` dark surfaces and `#E8701A` accent); Vision Coach keeps its dedicated dark, translucent HUD over the camera (`lib/screens/neurofit_shell.dart`, `lib/widgets/design_system_components.dart`, `lib/theme/neurofit_theme.dart`, `lib/screens/vision_coach_hud.dart`).

### Main screens and flows

| Current area | Existing screens/components | Real data / relevant services |
|---|---|---|
| Today / readiness | `readiness_hub_screen.dart`, readiness arc, biometrics tiles, adaptive-session action, wellness disclaimer | `HealthProvider`, `HealthConnectService`, local/API readiness calculator, `WorkoutProvider`, `TrainingStore` |
| Workouts | `workout_screen.dart`, `workout_logger_screen.dart`, `training_screen.dart`, exercise preview/detail, timer, calendar, guidance video and YouTube player | Built-in plan definitions, `WorkoutProvider`, `TrainingStore`, `WorkoutCatalogService`, `ApiService`, `YouTubeService` |
| Vision Coach | `vision_coach_hud.dart`, camera preview, exercise picker, capability and camera-angle labels, skeleton/cue overlay, tutorial launch | `VisionCoachProvider`, `MediaPipeService`, pure Dart `PoseAnalyzer` / `RepCounter`, `TrainingStore` form events, guidance route |
| Activity / progress | `progress_screen.dart`, charts and recent session/form-event summaries; training history tabs | `TrainingStore` sessions/readiness/form history; `HealthProvider`; legacy-history import for migration |
| Profile and account | `profile_screen.dart`, goals, privacy controls, login/register, onboarding, account security/session gate | `AuthProvider` / `AuthService`, local cached `UserProfile`, profile/privacy API routes |
| Coaching/tools | `ai_coach_screen.dart`, `training_tools.dart` | authenticated backend coach draft/chat, import/export, local training operations, admin route gated by backend response |

### Implemented design system

The clean light canvas and shared design tokens are implemented for Profile, Home, Workouts and Activity. The floating shell owns the shared navigation so child destinations do not draw duplicate bottom bars. Vision Coach remains the intentional dark-surface exception: its camera viewport is unobscured by the light canvas, while translucent dark HUD panels keep controls and cues legible. These are presentation changes; backend contracts and canonical local `TrainingStore` history remain the sources of data.

## 9. Entity → Screen map

| Reference pattern | Purpose | Bind to real entity / endpoint or local source |
|---|---|---|
| **Profile screen** | Identity, profile details, goals, privacy/settings | `UserProfile` from local cache and `GET /api/users/{uid}/profile`; edits via `PUT /api/users/profile`. Privacy via `/api/users/me/privacy-consent`, `/export`, and `DELETE /me`. Do not show membership/usage stats unless separately backed by real data; no membership/aggregate entity exists. |
| **Home screen** | Greeting, readiness and one actionable daily suggestion, two available stats | Greeting from `UserProfile` + local time. Readiness from `HealthProvider`/Health Connect and local `TrainingStore`; authenticated calculation/save via `/api/readiness/calculate` and `/score` when consented. Plan from `GET /api/workout/recommend?score={actualScore}`. No backend home summary/aggregate endpoint exists; use locally derived stats or show empty state. |
| **History/List screen** | Workout/session history, readiness trend, form-event history | Canonical app source: `TrainingStore` `session`, `readiness`, and `form_event` records. Signed-in sync uses `POST/GET /api/training/sync`. Existing direct-history API is `GET /api/users/{uid}/history?offset=&limit=`; `/progress` returns direct Mongo workout/readiness collections and may not represent the local operation log. Choose and label the canonical source; do not silently mix histories. |
| **Workouts tab** (domain tab) | Workout planner/catalog, routines, logged sessions | Built-in plans from `WorkoutCatalogService`; reference exercise lookup from `assets/data/exercises.json`; user routines/sessions from `TrainingStore`. Operation sync is `/api/training/sync`; `/api/workout/exercises` is only the backend's small static library, not the whole mobile catalog. AI plan proposal uses `POST /api/training/coach` and requires user review/save. |
| **Center + Vision Coach action** | The center `+` in `UiFloatingTabBar` pushes `/vision-coach` directly as a full-screen camera flow; no bottom bar covers the live preview. | `NeuroFitShell` owns the five-slot bar. `VisionCoachHud` uses the exercise capability registry, `MediaPipeService`, and Dart pose rules. Form events can be associated with a workout `sessionId`, saved in local `form_event`, then synced through `/api/training/sync`. Tutorials use `GET /api/guidance/videos`. The camera/HUD retains dark translucent surfaces while other redesigned destinations use the light design tokens. |
| **Activity tab** (second domain tab) | Progress, readiness history, workout consistency and recent coaching corrections | `TrainingStore.readinessHistory()`, completed local `session` records, `formHistory()` and Health Connect trends. If using server data, distinguish direct `/users/{uid}/history` and `/users/{uid}/progress` from operation-log sync; there is no unified activity aggregate endpoint. |
| **Bottom nav (5 slots)** | Persistent navigation across Home, Workouts, Activity and Profile, with the center `+` as the primary Vision Coach action. | Implemented by `NeuroFitShell` and `UiFloatingTabBar` as **[Home] [Workouts] [ + Vision Coach ] [Activity] [Profile]**. The center action opens `/vision-coach`; it is an action rather than a selectable content tab. Child screens suppress duplicate bars when hosted by the shell. |

## 10. Gaps & questions

1. **Approve navigation semantics:** the requested five slots differ from the current four-tab shell. Confirm that the center `+` opens Vision Coach directly (using the selected/supported exercise) and that Profile is a persistent fifth destination.
2. **Choose one history presentation contract:** local operation-based `TrainingStore` is the app's canonical offline-first source, while the direct workout/history/progress REST routes query separate Mongo collections. The new History/Activity UI must decide whether to render the canonical locally materialized store, direct API history, or a deliberate merge with deduplication. No unified backend activity endpoint currently exists.
3. **Profile data limitations:** backend has no membership/plan badge or aggregate usage stats. Keep those components out or replace them only with verified profile/training values; do not invent values to fill the reference layout.
4. **Health/readiness states:** Health Connect currently targets Android only, stress has no source, signals can be permission-missing, and server score routes require consent. Confirm whether the redesign should explain “offline/local” and unavailable signals directly on Home, while keeping scores unavailable when no measured inputs exist.
5. **Vision Coach capability and validation:** the combined registry contains three honest capability tiers, with most entries in `guidanceOnly`; tier labels and camera-view guidance must remain visible. Real-camera behavior still depends on device permission, orientation, framing and hardware testing. Confirm whether the UI brief expects the registry's existing tier behavior or a narrower supported-exercise picker.

**Additional contract gaps to keep visible during screen work:** `/api/workout/exercises` is not the 1,324-record bundled catalog; no routine CRUD endpoint exists apart from generic operation sync; AI routine generation returns an unpersisted draft; direct history pagination omits totals; no data-backed membership or home aggregate endpoint exists. These are product/API constraints, not a reason to fabricate UI data.
