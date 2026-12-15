# NeuroFit training additions

Open Home → Training to use the offline planner, exercise filters, detailed set log, editable history, activity grid, estimated 1RM, interactive progression charts, and superset tracker. Settings contains CSV/XML import previews, JSON sharing, plan PDF printing, body-weight goals, conflict choices and plate calculation. Exercise information pages support local image/GIF/video attachments.

## Local backend

The existing PostgreSQL and MongoDB configuration remains in use. Training sync uses MongoDB append-only operations isolated by verified Firebase UID. Set FIREBASE_PROJECT_ID to your existing Firebase project before enabling sync. Do not put service-account files or provider keys in the mobile app.

New requirements were installed into the existing Python 3.12 environment. Restart uvicorn to load new routes. No database reset is needed.

Passkey registration/login API foundations require PASSKEY_RP_ID, PASSKEY_ORIGINS and Android domain association; they stay disabled for local development.

COACH_BASE_URL, COACH_MODEL and optional COACH_API_KEY configure the optional coach endpoint. ADMIN_UIDS enables the protected admin API.

## Exercise provenance

assets/data/exercises.json contains 1,324 metadata records from hasaneyldrm/exercises-dataset (https://github.com/hasaneyldrm/exercises-dataset). MIT license included as EXERCISE_LICENSE.txt. Third-party media URLs and attribution fields were removed. Bundled animated demonstrations are not provided. Local attachments require user-owned/licensed media and do not sync.

## Completed features in this update

1. **Interactive Visual Progression Charts (`lib/training/progression_chart.dart`)**:
   - Zero-external-dependency, high-DPI custom canvas line and area charts.
   - Three selectable views:
     - **e1RM Strength Progression**: Interactive historical curve for any selected exercise with logged sets.
     - **Session Volume**: Total workout tonnage over completed sessions.
     - **Bodyweight Tracking**: User weigh-in trend line plotted against target goal weight line.
   - Tap-to-inspect interactive data point tooltips and KPI summary cards (Latest, Best, Avg, Goal).

2. **Cardio & Distance Logging**:
   - Integrated into the set logger modal in [training_screen.dart](file:///c:/Users/user/Desktop/NeuroFit/neurofit_app/lib/training/training_screen.dart).
   - Allows logging Distance (km) and Duration (seconds), with real-time pace calculation (`min/km`).
   - Recorded sets format distance, time, and pace clearly in workout summaries and history.

3. **Advanced Superset Execution Ordering**:
   - Exercises sharing the same non-empty `group` (e.g., `A`, `B`) are visually bound into a unified **Superset Block**.
   - Displays round progress (`Round X of Y`), with an alternating "Log Set" button that directs the user to the next exercise in the superset pair.

4. **Automatic Background Sync**:
   - Integrated into [training_store.dart](file:///c:/Users/user/Desktop/NeuroFit/neurofit_app/lib/training/training_store.dart) with `autoSync()`.
   - Automatically triggered on screen load and upon completing a workout session when online.

5. **Documentation Consolidation**:
   - Root [README.md](file:///c:/Users/user/Desktop/NeuroFit/README.md) updated with full architecture diagrams, subsystem indexes, and operational workflows.

## Remaining work

Full 17-language coverage/RTL, media attachment cloud sync, and physical device/emulator end-to-end smoke validation remain pending. Latest static analysis: 0 errors, 0 warnings.
