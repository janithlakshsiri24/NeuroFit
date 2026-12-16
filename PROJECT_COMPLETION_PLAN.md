# NeuroFit — Project Completion Plan

**Branch:** `develop-03` (created from `develop-02`)
**Plan opened:** 16 December 2026
**Status of this document:** living record. It is the single source of truth for completing NeuroFit, and it is updated at the end of every phase.

This plan was produced after a read-only discovery and audit pass over the whole repository. Every finding below cites the file and line that demonstrates it. Where something could not be proved without a device, a credential or a running service, it is recorded as unverified or blocked rather than assumed.

---

## 1. Executive project assessment

NeuroFit is a wellness and training application. It reads recovery signals from Android Health Connect, converts them into a daily readiness score, recommends and adapts workouts against that score, coaches the user through exercises with on-device camera pose analysis, and stores training history that syncs to a backend.

The system has two deployable parts. The client is a Flutter application targeting Android, in `neurofit_app/`, using Provider for state and Firebase for authentication. The server is a FastAPI application in `backend/fastapi/`, backed by PostgreSQL for user profiles and MongoDB for workout, readiness, training-operation, passkey and privacy data. A Node gateway described in earlier project documents has been retired and no longer exists in the tree.

The project's own status document, `03_COMPLETE_FEATURES_AND_SYSTEM_STATUS.md`, assesses the system at roughly 75–80% complete. This audit agrees with that assessment and did not find it over-stated. Most core areas have real implementations rather than placeholders: readiness scoring, workout recommendation and recalibration, offline-first storage with sync and conflict resolution, pose analysis for four movements, privacy export and deletion, and ownership-checked backend routes. There are no `TODO` or `FIXME` markers in the backend application code, and none in the Flutter `lib/` tree.

What stands between the current state and production readiness is not breadth of features. It is a set of specific defects, several of which stop a feature working entirely, together with an unfinished data migration, missing authentication on two public routes, and a lack of any continuous integration. These are enumerated in sections 4 to 9 and scheduled in section 10.

**Baseline measurements recorded on `develop-03` before any change** (commands and full outputs in section 12):

| Check | Result |
|---|---|
| `flutter analyze` | 73 issues found; 0 errors, 0 warnings, 73 info-level lints |
| `flutter test` | 55 of 55 passed |
| `python -m unittest discover -s tests` | 27 of 27 passed, 0.436s |
| `flutter build apk --debug` | see section 12 |

---

## 2. Existing architecture

**Client.** `neurofit_app/lib/` is organised into `config`, `models`, `providers`, `screens`, `services` (with a `catalog` subtree), `training`, `utils` and `widgets`. State is held in six `ChangeNotifier` providers registered in `main.dart:26-44`: authentication, health, training store, workout, vision coach and habit. Navigation uses named routes in `config/routes.dart:32-51`, each wrapped in `RequireAccount`, entering at `/session` through `SessionGate`. The backend base URL comes from the `NEUROFIT_API_BASE_URL` define and defaults to the Android emulator loopback `http://10.0.2.2:8000/api` (`config/constants.dart:4-7`); cleartext HTTP is permitted only for loopback hosts by `res/xml/network_security_config.xml`.

**Server.** `backend/fastapi/app/` splits into `routers`, `models`, `database` and `services`. Authentication is a shared `identity` dependency defined in `routers/training.py:18-37` that verifies a Firebase ID token with `check_revoked=True`; every other router imports it from there. Routes that write user data compare the token's uid against the uid in the path or body before acting.

**Data.** PostgreSQL holds a single `users` table created by `backend/database/postgres/init.sql:1-18`, read and written only through `app/database/postgres.py`. MongoDB holds `workout_sessions`, `readiness_scores`, `privacy_consents`, `readiness_rate_limits`, `training_operations`, `training_audit`, `passkey_challenges`, `passkey_credentials` and `tutorial_assignments`. There is no migration tool; `init.sql` is re-executed on every application start, so any future change that is not expressible as `CREATE ... IF NOT EXISTS` will never reach an existing database.

**Training history.** Two stores coexist. The legacy store, `services/workout_session_store.dart`, keeps workouts and readiness in SQLite `neurofit.db` and mirrors them to `/users/{uid}/history`. The canonical store, `training/training_store.dart`, is an operation log in `neurofit_training.db` synced through `/training/sync` with batched push, cursor pull, exponential retry and per-field conflict resolution. The migration from the first to the second is started but unfinished; this is finding group HIST and is the single largest correctness risk in the client.

---

## 3. Completed functionality

The following are implemented and are not to be rewritten. They are listed so that later work preserves them.

Email, Google and Facebook sign-in and account linking all work through Firebase Auth, with sign-up, password reset and email verification. Passkey registration and login are implemented end to end across `services/auth_service.dart:231-262` and `app/routers/passkeys.py`, using a WebAuthn challenge and a Firebase custom token.

Readiness scoring is implemented twice and deliberately kept in agreement: a Python engine in the backend and a Dart engine in `services/readiness_calculator.dart`, with `test/readiness_calculator_test.dart` asserting that the Dart results match recorded Python results from `readiness_cases.json`. Missing signals are reported as missing rather than silently defaulted.

Workout recommendation, weekly plan recalibration and readiness-driven substitution are implemented and covered by `weekly_plan_recalibration_test.dart` and `workout_recovery_test.dart`. Offline-first storage, batched sync, cursor pull, exponential backoff and user-resolved field conflicts are implemented in `training/training_store.dart:38-42, 340-355`.

On-device pose analysis using ML Kit is implemented for squat, push-up, plank and lunge, with repetition counting for squat and push-up, visibility and framing handling, and thorough unit coverage in `test/unit/pose_analysis_test.dart`. Privacy consent, data export and account deletion are implemented across `services/privacy_service.dart` and `app/routers/users.py:70-175`, with cloud consent failing closed.

On the server, ownership checks on user-data writes, Firebase token revocation checking, a MongoDB-backed readiness rate limit, and an explicit CORS allowlist are all present and correct.

---

## 4. Missing functionality

| ID | Priority | Finding | Evidence | Phase |
|---|---|---|---|---|
| PRIV-1 | P1 | No wellness/not-medical disclaimer exists anywhere in the user interface, while readiness titles and coach text read as prescriptive health advice. | No match in `lib/`; prescriptive copy at `screens/ai_coach_screen.dart:76,177-219` | 5 |
| INFRA-3 | P2 | No continuous integration of any kind: no workflow files exist. | no `.github/workflows/` | 6 |
| FE-6b | P2 | The camera coach offers no way to choose an exercise; it is fixed to one movement. | `widgets/vision_coach_hud.dart:15-16` | 4 |
| FE-9b | P2 | Workout reminders cannot be turned off, and are not cancelled on sign-out or account deletion. | `screens/training_screen.dart:228` | 4 |
| AND-1 | P2 | The Android manifest lacks the Health Connect permission-rationale activity and the Android 14 `VIEW_PERMISSION_USAGE` alias; the rationale intent appears only under `<queries>`. | `android/app/src/main/AndroidManifest.xml:11-17` | 5 |
| IOS-1 | P2 | `ios/Runner/Info.plist` has no `NSCameraUsageDescription`, so the pose coach would crash on iOS if ever built. | `ios/Runner/Info.plist` | 5 |

---

## 5. Incomplete functionality

| ID | Priority | Finding | Evidence | Phase |
|---|---|---|---|---|
| HIST-1 | P1 | The legacy-to-canonical import runs only when the Progress screen is opened, and has no "already migrated" marker, so every visit re-pages the entire remote history and rewrites legacy rows. | `screens/progress_screen.dart:37-40`; `services/workout_session_store.dart:110-113` | 2 |
| HIST-2 | P1 | Readiness was never migrated. It is still written to and read from the legacy store by three separate call sites. | `providers/health_provider.dart:32,132`; `screens/progress_screen.dart:42`; `screens/training_screen.dart:129` | 2 |
| HIST-3 | P1 | Imported sessions carry poor data: the name is set to the plan ID, the routine reference points to a routine that does not exist, and imported active sessions become permanently unfinished. | `training/workout_session_adapter.dart:13`; `training/training_store.dart:74-76` | 2 |
| HIST-4 | P2 | Legacy writes and reads are never retired, and a dead second copy of the migration exists. | `providers/workout_provider.dart:398-417` (never called) | 2 |
| HIST-5 | P2 | Three different fallback user identifiers are in use, and the offline demo prefix is not the one the sync skip-list checks, so demo users perform up to seven failing sync retries. | `training/training_store.dart:334,344`; `models/workout.py:43` | 2 |
| FE-1 | P1 | `ApiService.setAuthToken` is never called, so `/workout/recommend` is requested unauthenticated; `ApiService` also sets no timeouts of its own. | `services/api_service.dart:17-20,24`; `providers/workout_provider.dart:50` | 3 |
| FE-8 | P2 | Onboarding collects age group and current/target body shape but never saves them; "Update training profile" reopens onboarding with hard-coded defaults instead of the user's values. | `screens/onboarding_screen.dart:16-25,53-63` | 4 |
| BE-5 | P2 | `/api/form/analyze` and its shared internal token exist but nothing calls them, and the design places pose analysis on the device. | `app/routers/form_analysis.py:29`; `02_SYSTEM_ARCHITECTURE_AND_WORKFLOW.md:107,297` | 3 |

---

## 6. Bugs and technical issues

| ID | Priority | Finding | Evidence | Phase |
|---|---|---|---|---|
| DB-1 | **P0** | The MongoDB bootstrap script creates the `readiness_scores {user_id,date}` index as unique while the application creates the same index non-unique. MongoDB rejects a same-name index with different options, so a first start against a fresh Compose volume raises and aborts startup. | `backend/database/mongodb/init.js:3` vs `app/database/mongodb.py:24-26`; abort at `main.py:58-60` | 1 |
| BE-1 | **P0** | The readiness "upsert" keys on `datetime.now()`, a naive local timestamp with microseconds, so it never updates and inserts a new document on every call. | `app/routers/readiness.py:54`; `app/database/mongodb.py:60` | 1 |
| BE-3 | P1 | `/training/sync` can write part of a batch and then raise 413, leaving the client with no record of what was accepted. | `app/routers/training.py:66-69` | 1 |
| DB-2 | P1 | `workout_sessions` has no unique `(id,userId)` index, so concurrent upserts can duplicate a session; POST returns 201 even when it overwrites. | `app/database/mongodb.py:21` | 1 |
| FE-2 | P1 | Backing out of a workout leaves it active with no way to cancel. The next `startWorkout` returns early while the screen still opens the new plan, so `endWorkout` saves the previous plan's exercises. | `providers/workout_provider.dart:245-246` | 4 |
| FE-3 | P1 | `endWorkout` records every set as completed and `formCorrect: true` regardless of what happened; calories, heart rate and form corrections are never updated, so they are always zero. | `providers/workout_provider.dart:300-307` | 4 |
| FE-7 | P1 | The import menu offers "Apple Health" but the parser matches "Apple Health XML", so Apple files fall through to the CSV parser and fail. | `training/training_tools.dart:55` vs `training/training_import.dart:49` | 4 |
| FE-5 | P2 | The HRV sparkline can never render because the health service returns at most one combined reading; HRV also takes the last data point rather than the most recent; "Start Adaptive Workout" opens the logger instead of the adaptive plan. | `services/health_connect_service.dart:65-66,92-101`; `screens/readiness_hub_screen.dart:167,219-221` | 4 |
| FE-4 | P2 | Exercise detail hard-codes a 30s duration label and 30s/10s timers for every exercise, and `_lastCorrection` is never assigned so the form overlay never shows a correction. | `screens/exercise_detail_screen.dart:67,140,165` | 4 |
| FE-10 | P2 | `video['channel']!` throws if the field is absent; the AI coach falls back to a readiness of 75 when no data exists. | `screens/guidance_video_screen.dart:124`; `screens/ai_coach_screen.dart:119` | 4 |
| FE-9a | P2 | Weekly reminder IDs are `9100 + weekday`, so two routines on the same weekday overwrite each other. | `screens/training_screen.dart:228` | 4 |
| BE-6 | P2 | Deprecated `@app.on_event` startup/shutdown handlers; a database that is briefly unavailable aborts startup rather than being retried. | `app/main.py:48,63` | 3 |
| AUTH-1 | P2 | Sign-out never calls `FacebookAuth.logOut`, so the Facebook session persists; the offline demo session is not restored after a restart. | `services/auth_service.dart:215-220,337-344` | 5 |

---

## 7. Security and performance risks

| ID | Priority | Finding | Evidence | Phase |
|---|---|---|---|---|
| SEC-1 | **P0** | `/coach/chat` accepts an `http://` endpoint while sending the provider API key, unlike `/coach` which requires HTTPS. It also swallows every exception without logging and silently returns canned text, and its prompt inputs are unbounded. | `app/routers/training.py:173-174,211,231-232` | 1 |
| SEC-2 | **P0** | `/guidance/videos` is unauthenticated, writes to MongoDB without authentication, spends the YouTube quota, and its single global 5-second throttle lets any caller make the route busy for every user. `/passkeys/login/options` and `/coach` are likewise unauthenticated or unlimited. | `app/routers/guidance.py:35,79-82`; `app/routers/passkeys.py:90`; `app/routers/training.py:136` | 1 |
| SEC-3 | P1 | No security headers, no TrustedHost, no request size limit; `/docs` and `/openapi.json` are exposed unconditionally. | `app/main.py:16-37` | 1 |
| BE-2 | P1 | Input validation is missing throughout: profile fields have no length limits although the columns are `VARCHAR(255/120/80/40)` so oversized input becomes a 500; `email` and `created_at` are taken from the client rather than the token; biometric and workout models are unbounded; `/workout/recommend?score` is unbounded. | `app/models/user.py`; `app/models/readiness.py:8-14`; `app/models/workout.py:43`; `app/routers/workout.py:10` | 1 |
| BE-4 | P1 | No global exception handler and no logging anywhere, so database errors surface as raw 500s with inconsistent shapes and leave no audit trail. | absence across `app/` | 1 |
| SEC-4 | P2 | `ADMIN_UIDS` is split without trimming whitespace; the admin route returns every user uid; the client shows the administrator section to every user. | `app/routers/training.py:103,108`; `training/training_tools.dart:43-45` | 1 |
| PRIV-2 | P1 | Local erase deletes every `nf_habit_*` and `tutorial_*` key, affecting other accounts on the same device; the export file is left in the temporary directory after sharing; a snackbar claims a Health Connect permission request that does not happen; consent is not part of onboarding. | `services/privacy_service.dart:134-141`; `screens/privacy_controls_screen.dart` | 5 |
| INFRA-1 | P1 | Compose sets `GOOGLE_APPLICATION_CREDENTIALS` but mounts no credential file, so Firebase token verification with revocation checking would fail in Docker; MongoDB runs with no authentication; both database ports are published on all host interfaces; `depends_on` has no health conditions and there is no restart policy, so the API can exit when it starts before a database. | `backend/docker-compose.yml:9,16,33,41,45` | 3 |
| INFRA-2 | P2 | The image runs as root, has no HEALTHCHECK, no `.dockerignore` and no `--proxy-headers`; `mcp` is imported but absent from requirements; `numpy` is pinned but never imported; three dependencies are unpinned ranges with no lock file. | `backend/fastapi/Dockerfile`; `backend/fastapi/requirements.txt` | 3 |

---

## 8. Code quality and maintenance

| ID | Priority | Finding | Evidence | Phase |
|---|---|---|---|---|
| QC-1 | P3 | Dead code: `utils/workout_algorithm.dart` and `widgets/habit_streak_card.dart` are imported nowhere; `HabitProvider` exists only for that dead card and seeds a fabricated streak of 5; `sendHeartRate`/`sendWorkoutStatus` are empty stubs; several constants are unused; `app/models/biometric.py` is unused. | `providers/habit_provider.dart:43`; `providers/vision_coach_provider.dart:220-226`; `config/constants.dart` | 7 |
| QC-2 | P3 | Unused packages: `fl_chart`, `http_parser`, `permission_handler`, `url_launcher`, and `flutter_localizations` with no delegates configured. | `pubspec.yaml` | 7 |
| QC-3 | P3 | About 37 MB of bundled assets under `assets/images/**` and `assets/icons/` are never referenced in code. | `pubspec.yaml` asset section | 7 |
| QC-4 | P3 | 73 analyzer info lints, predominantly `curly_braces_in_flow_control_structures`. | `flutter analyze` | 7 |
| DOC-1 | P3 | Documentation contradicts the tree: a retired Node gateway is still listed as a module, `.video-tools` is called empty when it holds 167 MB of vendored packages, `workout_guides` is described as read by the backend when nothing references it, `Extra/.gitkeep` is referenced but absent, absolute `file:///c:/Users/...` links appear in two documents, and `NEUROFIT_MCP_UID` is undocumented. | `02_SYSTEM_ARCHITECTURE_AND_WORKFLOW.md:180,197,316,350,358,361`; `README.md`; `TRAINING_IMPLEMENTATION.md` | 7 |

---

## 9. Testing gaps

Existing coverage is 55 Flutter tests and 27 backend tests, all passing. The gaps below are what those numbers do not cover.

**Backend untested:** the real `identity` dependency and revocation handling, profile create/read, export, deletion, consent, all passkey routes, both coach routes and the chat quota, guidance, admin, the sync pull path and the 413 branch, the readiness rate limiter, all PostgreSQL code, MongoDB index creation, and application startup.

**Client untested:** `TrainingStore` SQLite persistence, operation merging and conflict resolution, `sync()` and cursor handling, the real legacy import, `AuthService` and the providers, `PrivacyService` export and erase, `HealthConnectService`, notifications, and CSV/Apple-XML import (which is where FE-7 sits). `test/widget_test.dart` asserts `findsNothing` and omits the TrainingStore provider, so it verifies nothing.

**QA-1 (P1):** add the backend and client tests listed above, in phase 8, with each new test tied to the finding it protects.

---

## 10. Implementation roadmap

Phases run in dependency order. Each is implemented, tested, self-reviewed, fixed, re-tested, recorded here and committed before the next begins.

| Phase | Objective | Findings | Gate |
|---|---|---|---|
| 1 | Critical stability and security | DB-1, DB-2, BE-1, BE-2, BE-3, BE-4, SEC-1, SEC-2, SEC-3, SEC-4 | Backend tests pass, including new tests for each fix |
| 2 | One training history | HIST-1 … HIST-5 | Flutter tests pass, including real-SQLite migration tests |
| 3 | API, integration and infrastructure | FE-1, BE-5, BE-6, INFRA-1, INFRA-2 | `docker compose config` valid; `/health` answers on a live stack |
| 4 | Frontend features and workflow bugs | FE-2 … FE-10 | Flutter tests pass, including new regression tests |
| 5 | Auth, privacy and compliance | PRIV-1, PRIV-2, AUTH-1, AND-1, IOS-1 | Disclaimer present; erase scoping test passes |
| 6 | Continuous integration | INFRA-3, BLOCKED-1 documented | Workflow runs all three suites |
| 7 | Cleanup and documentation | QC-1 … QC-4, DOC-1 | Analyze clean of removed code; docs match the tree |
| 8 | Testing, regression and final report | QA-1 | Full gate in section 12 |

**Deferred, with reasons.** These are recorded as out of scope for this effort by decision, not forgotten. The machine-learning personalization engine and overtraining classifier are deferred because they require longitudinal outcome data and a labelled dataset that does not exist. The WebSocket pose-feedback gateway is deferred because pose analysis runs on the device by design and a server round-trip would make latency worse, not better. iOS HealthKit, Podfile and entitlements are deferred because the product targets Android and no iOS build or signing identity is available. Nutrition, social features and Firebase Cloud Messaging are described as future enhancements in the proposal itself.

**Blocked on the user.** BLOCKED-1: the Android application ID is still `com.example.neurofit_app`. Changing the ID requires registering the new package in the Firebase console and replacing `google-services.json`. Release signing now requires an external keystore and four environment variables; the build fails closed when they are absent. Other external blockers: a Firebase service-account credential for Admin operations, a YouTube Data API key, a coach provider key, a physical device for Facebook and Apple sign-in and camera validation, and a labelled pose dataset for accuracy claims.

---

## 11. Acceptance criteria

The project is complete when all of the following hold and are evidenced in section 12.

1. Every P0 and P1 finding is VERIFIED or explicitly BLOCKED with a stated external cause.
2. `flutter analyze` reports zero errors and zero warnings.
3. `flutter test` passes in full, including the new tests named in phases 2, 4, 5 and 8.
4. The backend suite passes in full, including the new tests named in phases 1 and 8.
5. `flutter build apk --debug` succeeds.
6. `docker compose config` validates and a built stack answers `/health`, proving DB-1 is fixed against a real MongoDB.
7. No route that writes user data or spends a paid quota is reachable without authentication.
8. Readiness and workout history are read from one canonical store, and the legacy import runs once per user.
9. A wellness/not-medical disclaimer is visible before and during coaching.
10. Account deletion and local erase affect only the acting user.
11. No feature is left silently replaced by placeholder behaviour; any remaining fallback says so in the interface.
12. The documentation in the repository matches the tree.

A successful compilation alone does not satisfy these criteria.

---

## 12. Final verification strategy

The following commands are the gate. Their actual outputs are recorded in the implementation history as each phase completes, and in the final report.

```
cd neurofit_app && flutter pub get && flutter analyze && flutter test
cd neurofit_app && flutter build apk --debug     # JAVA_HOME=C:\Program Files\Java\jdk-21.0.13.0.3
cd backend/fastapi && python -m unittest discover -s tests -v
cd backend && docker compose config && docker compose up --build -d && curl localhost:8000/health && docker compose down
```

`integration_test/neurofit_smoke_test.dart` requires real Firebase test credentials passed by `--dart-define` and a device or emulator. It is run if those become available; otherwise it is recorded as an external blocker rather than reported as passing.

---

## 13. Implementation history

Status vocabulary: NOT STARTED, IN PROGRESS, BLOCKED, IMPLEMENTED, TESTING, REVIEW REQUIRED, VERIFIED, DEFERRED. Nothing is marked VERIFIED without recorded evidence.

### Step 0 — Baseline — VERIFIED

Branch `develop-03` created from `develop-02` at commit `26d2dde`. `.gitignore` extended to ignore `*.zip` so that local plugin archives cannot be committed by accident. `03_COMPLETE_FEATURES_AND_SYSTEM_STATUS.md` brought under version control.

Baseline on an unmodified tree:

```
$ flutter analyze
73 issues found. (ran in 8.9s)      # 0 errors, 0 warnings, 73 info

$ flutter test
00:19 +55: All tests passed!

$ python -m unittest discover -s tests
Ran 27 tests in 0.436s
OK
```

Toolchain confirmed on this machine: Flutter 3.44.8 (Dart 3.12.2), Python 3.12.10, Docker 29.4.3, Android SDK with platforms 34–36.1 and the pinned NDK, and JDK 17 and 21 alongside JDK 26. Gradle 8.14 does not support JDK 26, so Android builds set `JAVA_HOME` to JDK 21.

### Phase 1 — Critical stability and security — VERIFIED

| ID | Change | Status |
|---|---|---|
| DB-1 | `_ensure_index` in `app/database/mongodb.py` pins every index name and replaces a stored definition whose options differ instead of raising out of startup. `backend/database/mongodb/init.js` now creates exactly the same names and options. Where a collection already holds duplicates the index is built without the constraint, recorded in `degraded_indexes` and reported by `/health`, rather than aborting or deleting anybody's data. | VERIFIED |
| BE-1 | Readiness is keyed on `day`, a canonical UTC calendar date, through `readiness_day()`. All three readiness routes return it, and `save_readiness_score` upserts on `(user_id, day)`. Repeated saves in one day now update one document. | VERIFIED |
| BE-2 | Bounds added across `models/user.py` (matching the SQL column widths), `models/readiness.py`, `models/workout.py` and the `score`, `hrv`, `sleep`, `resting_hr` and `stress` query parameters. `WorkoutSession.user_id` lost its `"local-user"` default. `PUT /users/profile` now takes the email from the verified token when the token carries one. | VERIFIED |
| BE-3 | `/training/sync` validates every operation in the batch before writing any of it, and names the offending edit in the 413. | VERIFIED |
| BE-4 | A global exception handler returns one shape and logs the detail; logging is configured in `main.py`. | VERIFIED |
| DB-2 | Unique `(id, userId)` index on `workout_sessions`; `save_workout_session` reports whether it created a session, and `POST /workout/session` answers 200 rather than 201 when it replaced one. | VERIFIED |
| SEC-1 | `assert_transport_is_safe` refuses to send a provider key anywhere but HTTPS or loopback, and both coach routes use it. Provider failures are logged instead of swallowed. A readiness of 0 is no longer read as missing and silently replaced by 75. The fallback text is returned with `source: "offline"`, says it is offline, and no longer prescribes training loads. | VERIFIED |
| SEC-2 | `/guidance/videos` requires a signed-in caller and a per-account limit, so it can no longer be used anonymously to spend the YouTube quota or write assignments. Its global throttle now queues callers instead of returning "busy" to someone who did nothing wrong. `/passkeys/login/*` is limited by client address, which is the most that a route whose purpose is obtaining a token can do. `/training/coach` gained the quota that `/coach/chat` already had. | VERIFIED |
| SEC-3 | Baseline security headers on every response, an early rejection of oversized bodies, HSTS in production, and `/docs`, `/redoc` and `/openapi.json` withdrawn when `ENV=production`. | VERIFIED |
| SEC-4 | `ADMIN_UIDS` entries are trimmed, so a list written with spaces works and an empty list admits nobody. Hiding the client's administrator section is FE work and is scheduled in phase 4. | IN PROGRESS |
| BE-6 | Brought forward from phase 3 because it is in the same file: `@app.on_event` replaced by a lifespan handler, which retries the databases with backoff instead of aborting when one is slow to accept connections. | VERIFIED |
| FE-1 | Brought forward from phase 3 because authenticating guidance required it: `lib/services/auth_token.dart` is the single place a Firebase ID token is obtained. `ApiService` now attaches one to all twelve calls and applies a 20-second timeout; `YouTubeService` sends one and reports 401 and 429 distinctly. | VERIFIED |

Two defects were found in this phase's own work by its tests and fixed: `_ensure_index` did not downgrade a unique index when the very first creation attempt hit duplicates, and one test asserted a wrong expected string. Both were corrected rather than accommodated.

**Known behaviour change:** tutorial search now requires sign-in, so offline-demo users see "Sign in to search tutorials." instead of results. This is the intended consequence of SEC-2.

```
$ python -m unittest discover -s tests
Ran 67 tests in 0.621s                 # 27 existing, 40 added by this phase
OK

$ flutter analyze
73 issues found.                       # 0 errors, 0 warnings, unchanged

$ flutter test
00:12 +55: All tests passed!

$ flutter build apk --debug            # baseline, JAVA_HOME=JDK 21
√ Built build\app\outputs\flutter-apk\app-debug.apk   (448.9s)
```

### Phase 2 — One training history — VERIFIED

| ID | Change | Status |
|---|---|---|
| FE-2 | `TrainingStore` is now the only training history. One account identifier (`accountIdFor`, `offlineAccountId`) replaces the several spellings the app used, and rows written under the old `local-user` identifier are adopted once, so an offline user does not lose history. A signed-in account is never handed those rows. | VERIFIED |
| FE-3 | Readiness is canonical in the same store: `readinessEntityId` keys one entity per UTC day, so a later score for a day replaces the earlier one instead of accumulating duplicates. `readinessHistory` returns newest first, skips a malformed record rather than failing the whole history, and keeps its signals across a restart. | VERIFIED |
| FE-4 | `migrateLegacyHistory` imports the old workout and readiness stores exactly once per account, guarded by the SharedPreferences key `trainingMigrated:$account`. A failure leaves the marker unset so the import is retried, and a partial import is not duplicated on that retry. Each account migrates separately, and the marker survives a restart. | VERIFIED |
| FE-5 | Imported sessions are usable history rather than fragments: `legacyWorkoutName()` gives a readable name (including when the plan id is empty), the dangling `routineId` is dropped, and a session left active is imported as finished history with a `finishedAt` that falls back to `startTime`. | VERIFIED |
| FE-6 | The duplicate migration path was removed, so there is one import route, not two that could race. | VERIFIED |

A performance defect in this phase's own work was found by its tests and fixed rather than accommodated: every `TrainingStore` instance re-read and re-parsed the 16 MB `assets/data/exercises.json`, which hung the suite. The catalog is now loaded once per process behind `_catalogCache`, guarded so that a missing catalog cannot block training storage, with a `catalogForTesting` seam.

**Toolchain blocker resolved, and worth recording.** The tests exercise real SQLite through `sqflite_common_ffi` rather than a hand-written fake. `sqlite3` 3.x builds SQLite through Flutter's native-assets hook, which needs a C toolchain; this machine has Visual Studio 2022 **without** the C++ workload, so the hook hung with no output and left a lock behind. Disabling native assets is not an escape — `sqlite3` 3.x refuses to load without them. `sqlite3` is therefore pinned to `^2.4.0` (resolving 2.9.4), which loads the system SQLite at runtime, and `sqflite_common_ffi` to `2.3.3`, whose constraint (`>=2.3.0 <4.0.0`) permits it. The test run needs a `sqlite3.dll` on `PATH`; this machine's CPython supplies one. Linux CI runners have SQLite present, so this constrains local Windows runs only.

```
$ flutter test test/training_store_migration_test.dart
00:00 +19: All tests passed!          # real SQLite, not a fake

$ flutter test
00:18 +74: All tests passed!          # 55 baseline + 19 added by this phase

$ flutter analyze
74 issues found.                      # 0 errors, 0 warnings; +1 info vs phase 1

$ python -m unittest discover -s tests
Ran 67 tests in 0.706s                # unchanged by this phase
OK
```

### Phase 3 — Proposal conformance — VERIFIED

Raised by reading the supplied `Proposal.pdf` and `Interim Report_E248337.pdf`.
These are requirement failures rather than defects: the code worked, but not to
the specification the project agreed to.

| ID | Change | Status |
|---|---|---|
| CONF-1 | **Critical-readiness safety floor.** Appendix E requires that a critically low readiness is never answered with loaded or high-intensity training. The delivered engine satisfied this only incidentally, because its lowest band happened to start at 39; nothing stated or tested the rule, so retuning the bands would have removed the guarantee silently. `WorkoutEngine.CRITICAL_READINESS_THRESHOLD` (25) and `_apply_safety_floor` now express it explicitly, with `WorkoutProvider.criticalReadinessThreshold` mirroring it in the client. The nested threshold conditionals were replaced by `BAND_THRESHOLDS`. | VERIFIED |
| CONF-2 | **Proposal readiness categories.** The engines named the lower two bands `low` and `rest`; the proposal names four categories `Optimal, Moderate, Compromised, Critical Recovery`. Both engines now emit `optimal / moderate / compromised / critical_recovery`, the Flutter model exposes `category` (display label) and `categorySlug` (machine form), and the 4,860-case recorded fixture compares the slug, so it now cross-validates the two engines on an identical vocabulary rather than on a lowercased label. | VERIFIED |
| CONF-3 | **Biometric signal coverage.** The app read 3 of the signals the proposal specifies. Sleep stages (deep, REM, light, awake), respiratory rate and active energy are now requested and read, with `READ_RESPIRATORY_RATE` and `READ_ACTIVE_CALORIES_BURNED` added to the manifest (`READ_SLEEP` already covers stages). The derived seven-day HRV trend and resting-heart-rate deviation the proposal's formula expects are computed by `computeRecoveryTrends`. Absent signals are reported in `signalsMissing`, never defaulted. | VERIFIED |
| CONF-4 | **HRV was not the latest reading.** `fetchBiometricData` took whichever HRV point was iterated last, which is not the most recent one. Aggregation now selects by timestamp. | VERIFIED |

**Design note.** The aggregation was extracted from `HealthConnectService` into `lib/services/health_aggregation.dart`, operating on a neutral `HealthSample` rather than the platform's `HealthDataPoint`. The logic needs no device, no Health Connect and no permission grant, so moving it made the whole of it testable on the desktop test VM — which is the only place this project can currently run tests at all. The service keeps the platform call and the mapping.

**Deliberately deferred, and stated rather than hidden.** The additional signals are read, aggregated and exposed through `fetchAggregate` and `fetchRecoveryTrends`, but they do **not** yet feed the readiness score. Changing the formula means changing both engines in step and regenerating the 4,860-case fixture that cross-validates them, which is a larger change than this phase; the acceptance criterion agreed for this phase was a read path, a test, and absent signals reported rather than defaulted. Until that follow-on work is done the extra signals are collected and surfaced but not scored, and no claim should be made that the proposal's full readiness formula is implemented.

One defect in this phase's own test was found and corrected rather than accommodated: a test asserted that an unknown readiness yields an Active Recovery plan. It does not — `fetchDailyWorkout` returns no plan at all when the score is null, which is the safer behaviour, since it declines to prescribe anything rather than guessing an intensity. The test was corrected to assert the real contract.

```
$ python -m unittest discover -s tests
Ran 76 tests in 0.670s                 # 67 before, 9 added by this phase
OK

$ flutter test
00:16 +103: All tests passed!           # 85 before, 18 added by this phase

$ flutter analyze
72 issues found.                        # 0 errors, 0 warnings; 2 fewer than phase 2
```

### Phase 4 — API, integration and infrastructure — VERIFIED

| ID | Change | Status |
|---|---|---|
| INF-1 | Postgres and MongoDB are published on `127.0.0.1` only. They were published on all interfaces, which exposed both databases to anything that could reach the host. The published host ports are now configurable (`POSTGRES_HOST_PORT`, `MONGO_HOST_PORT`, `API_HOST_PORT`) so the stack can run alongside another local database instead of failing to bind. | VERIFIED |
| INF-2 | Health conditions on both databases, with `depends_on: condition: service_healthy`, so the API no longer starts against a database that is not accepting connections, and `restart: unless-stopped` on every service. | VERIFIED |
| INF-3 | The image runs as unprivileged `appuser` (uid 10001), declares a `HEALTHCHECK`, sets `PYTHONUNBUFFERED`, and starts uvicorn with `--proxy-headers`, without which the passkey rate limiter keys on the proxy address rather than the caller's. A `.dockerignore` keeps `.env`, caches, `.git` and any service-account key out of the build context. | VERIFIED |
| INF-4 | The Firebase service-account key is mounted read-only at `/run/secrets/firebase`. `GOOGLE_APPLICATION_CREDENTIALS` previously named a path that was never present in the image, so Firebase credentials could not load however it was set. | VERIFIED |
| INF-5 | `numpy` removed (nothing imports it) and `mcp` added (`training_mcp.py` imports `mcp.server.fastmcp` and it was missing from the image). | VERIFIED |
| INF-6 | MongoDB now **requires** authentication. `MONGO_ROOT_USERNAME` and `MONGO_ROOT_PASSWORD` are mandatory, the health check authenticates, and `MONGODB_URI` is built against `authSource=admin`. | VERIFIED |

**MongoDB authentication is now enabled, with the volume recreated on the user's explicit instruction.** MongoDB creates the root user only when the data directory is first initialised, so authentication could not be turned on without recreating `backend_mongo_data`. Before removing it the volume was inspected: it held the `neurofit` database with `readiness_scores` and `workout_sessions` both at **0 documents**, so only empty scaffolding was discarded and no user data was lost. `infra_mongo_data`, which belongs to a separate running stack, was not touched.

Enforcement was tested rather than assumed: an unauthenticated `listDatabases` is refused with `Unauthorized`, and the same command with credentials succeeds.

**`/api/form/analyze` was kept, against the plan, and here is why.** The phase called for removing it as an unused route carrying a shared static token. Reading it changed the premise: `require_internal_service_token` compares with `hmac.compare_digest` and returns 503 when no token is configured, so it fails closed and is not the liability the finding described. What remains is an architectural argument — it duplicates the on-device pose analysis and has no client caller — which is a product decision rather than a defect. Deleting roughly 300 lines of tested code (`form_analyzer.py` plus 9 passing tests) on an architectural preference is not something to do unprompted, so the route stands and the decision is referred to the user.

**Verification, and what it proves beyond this phase.** The stack was built and run in an isolated Compose project (`-p neurofit-verify`) on alternate ports, because another local stack was already bound to 5432 and 27017 and existing volumes hold data initialised with other credentials. Its throwaway volumes were then removed with `down -v`; the four pre-existing volumes and the running containers were left untouched.

This is also the first real-MongoDB verification of the phase-1 index work: `/health` reported no `degraded_indexes` and startup logged no index conflict, which unit tests with a mocked driver could not establish. The phase-1 database retry and backoff was observed working as designed when the API met a Postgres volume whose password did not match.

```
$ docker compose config
(valid; databases bound to host_ip 127.0.0.1, both dependants gated on service_healthy)

$ docker compose -p neurofit-verify up --build -d
Container neurofit-verify-postgres-1  Healthy
Container neurofit-verify-mongodb-1   Healthy
Container neurofit-verify-fastapi-1   Started

$ curl 127.0.0.1:58000/health
{"status":"healthy","service":"neurofit-api","postgresql":true,"mongodb":true}

$ docker compose -p neurofit-verify exec fastapi id
uid=10001(appuser) gid=999(appuser) groups=999(appuser)

$ docker compose -p neurofit-verify exec mongodb mongosh --eval 'db.adminCommand({listDatabases:1})'
REFUSED: Unauthorized                            # authentication is enforced
$ ... mongosh -u neurofit -p *** --authenticationDatabase admin ...
OK: admin,config,local,neurofit

$ docker compose -p neurofit-verify ps
fastapi   Up (healthy)    mongodb   Up (healthy)    postgres   Up (healthy)

$ python -m unittest discover -s tests
Ran 76 tests in 0.660s
OK
```

| Phase | Status |
|---|---|
| 0 Baseline | VERIFIED |
| 1 Critical stability and security | VERIFIED |
| 2 One training history | VERIFIED |
| 3 Proposal conformance (safety rule, categories, signals) | VERIFIED |
| 4 API, integration and infrastructure | VERIFIED |
| 5 Frontend features and workflow bugs | IMPLEMENTED LOCALLY in `ff0a1e6`; device flows unverified |
| 6 Auth, privacy and compliance | IMPLEMENTED LOCALLY in `ff0a1e6`; live provider flows unverified |
| 7 Continuous integration | WORKFLOW COMMITTED LOCALLY; push rejected because the GitHub credential lacks workflow permission |
| 8 Cleanup and documentation | IMPLEMENTED LOCALLY in `ff0a1e6`; unused media archived outside the repository |
| 9 Testing and regression | IN PROGRESS; import, reminder, API and onboarding coverage added locally after `ff0a1e6` |
| 10 Real-device and release validation | IN PROGRESS; emulator available, release ID/signing and external provider setup pending |

The local post-phase-8 baseline was 106 passing Flutter tests, 76 passing backend tests, valid Compose configuration and zero Flutter analyzer errors or warnings (74 info lints). Those counts precede the new Phase 9 tests. The GitHub workflow has not run remotely. An earlier weighted completion estimate of 67% is a judgment about core scope and evidence, not a measured percentage.

### Phase 9–10 follow-up (local verification)

- Replaced the no-op widget test with an onboarding assertion for the wellness notice and optional consent. Added focused tests for offline auth identity, account-scoped offline consent, CSV/Apple XML import, reminder IDs, API readiness requests/errors and the unsupported-platform Health Connect fallback. These tests verify local logic; they do not exercise live Firebase or Health Connect.
- An Android debug APK built with JDK 21, installed over the existing emulator app without clearing data, and launched successfully. The emulator showed the Today readiness fallback because Health Connect was unavailable. Camera permission was granted and camera frames appeared in Android logs, but the emulator is not a labelled human-movement source, so pose accuracy and latency remain unverified.
- The first coach screen capture showed the floating navigation covering the form-check action. `VisionCoachHud` now accepts shell bottom padding to keep that action above the navigation. A rebuilt APK was installed and the emulator capture confirms the action is visible above the navigation; it remains disabled while the camera is preparing or no body is detected.
- After these local changes, `flutter test` passes all 114 tests and `flutter analyze --no-fatal-infos` reports zero errors and zero warnings (74 info lints).
- The Android application ID and Firebase registration both remain `com.example.neurofit_app`. Do not change the package ID without registering the replacement in Firebase and updating `google-services.json`. Release signing now uses a dedicated configuration that requires an external keystore; no release signing key or external provider credentials are available in this repository.
- GitHub CI remains blocked by the Git credential's missing workflow scope. The owner will update access later; no remote CI run can be claimed yet.

### Further Phase 9–10 checks

- Focused auth, privacy and reminder tests now also check that offline mode refuses cloud sign-in, refuses consent for an unauthenticated cloud account, and leaves new routine reminders off by default. All seven tests in those three files pass.
- The Android emulator was no longer connected during this follow-up, so the earlier emulator capture is the last device evidence. Live Firebase sign-in, Health Connect reads, movement accuracy, video playback and release signing are still unverified.

### Additional verification in this pass

- Four new backend route tests cover anonymous privacy requests, current-policy consent updates, account-scoped export queries and account-scoped deletion. The complete backend suite passes all 80 tests.
- Android debug APK builds with the new signing setup. An attempted release build fails at `preReleaseBuild` with an explicit missing-keystore message, instead of signing with the debug key. A signed release remains blocked until a keystore and final application ID/Firebase registration are supplied.
- The owner has an Android phone and was given USB-debugging connection steps. No phone appeared in `adb devices` during this pass, so Health Connect, camera movement, video and provider checks remain open.
