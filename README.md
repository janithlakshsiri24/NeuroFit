# NeuroFit

NeuroFit is a Flutter fitness-coaching app with Firebase sign-in, Android Health Connect readiness inputs, on-device pose coaching, workout logging, and offline-first training data. FastAPI, PostgreSQL and MongoDB provide optional authenticated profile/history sync. Readiness and form cues are heuristics, not medical assessments.

---

## Architecture & Subsystems

```
┌───────────────────────────────────────────────────────────────┐
│                    Flutter Client (Mobile)                    │
│   • On-device Google ML Kit pose landmarks                    │
│   • Readiness heuristic (measured HRV, sleep; optional stress)│
│   • Embedded YouTube Video Guidance with Android PiP          │
│   • Offline operation log with field-level conflict tracking  │
│   • Interactive Progression Charts (e1RM, Volume, Weight)     │
│   • Superset Execution Ordering & Cardio Distance Tracking    │
│   • SQLite / SharedPreferences local persistence              │
└───────────────────────────────┬───────────────────────────────┘
                                │
                                ▼
┌───────────────────────────────────────────────────────────────┐
│                     FastAPI REST Backend                      │
│   • /api/users      : Profile sync & management               │
│   • /api/workout    : Workout sessions & exercise history     │
│   • /api/readiness  : Physiological readiness scoring         │
│   • /api/training   : Append-only operation sync              │
│   • /api/guidance   : YouTube cached video assignments        │
│   • /api/passkeys   : FIDO2 / WebAuthn authentication         │
│   • /api/training/coach : Optional AI Coach drafting           │
└───────────────────┬───────────────────────┬───────────────────┘
                    │                       │
                    ▼                       ▼
      ┌─────────────────────────┐ ┌─────────────────────────┐
      │   PostgreSQL Database   │ │    MongoDB Database     │
      │  Structured user        │ │  Time-series workout    │
      │  user profiles          │ │  sessions, readiness,    │
      │                         │ │  operations and consent  │
      └─────────────────────────┘ └─────────────────────────┘
```




## Specialized Documentation & Guides

- [Credentials and API keys](01_CREDENTIALS_AND_API_KEYS.md) — credential locations, required variables and safe setup (never contains secret values).
- [System architecture and workflow](02_SYSTEM_ARCHITECTURE_AND_WORKFLOW.md) — implemented architecture, data flow, APIs, setup, verification and known limits.
- [Training implementation](TRAINING_IMPLEMENTATION.md) — offline training subsystem and sync behavior.
- [Authentication setup](neurofit_app/AUTH_SETUP.md) — Firebase providers and passkey setup.
- [YouTube playback](backend/fastapi/YOUTUBE_PLAYBACK.md) — tutorial playback and assignment pipeline.

---

## Key Features

1. **AI Vision Coach (`neurofit_app/lib/screens/vision_coach_hud.dart`)**:
   - Camera pose landmarks with throttled inference (targeted at 10 FPS by the app throttle).
   - 2D angle/visibility rules, rep counting and posture cues for supported movements; not validated as clinical biomechanics.

2. **Physiological Recovery Engine (`neurofit_app/lib/providers/health_provider.dart`)**:
   - Averages available HRV, sleep and optional stress components; measured resting heart rate adjusts the result.
   - Reports missing inputs and feeds daily workout intensity recommendations; the heuristic is not a validated physiological model.

3. **Advanced Offline Training Subsystem (`neurofit_app/lib/training`)**:
   - **1,324 Exercise Catalog** bundled locally from the MIT-licensed exercises-dataset.
   - **Interactive Progression Charts** ([progression_chart.dart](neurofit_app/lib/training/progression_chart.dart)): High-DPI canvas charts for estimated 1RM growth, session volume curves, and bodyweight tracking.
   - **Advanced Superset Execution**: Intelligent grouping of paired exercises with alternating round indicators (`Round X of Y: Exercise A1 → Exercise A2`) and quick-log actions.
   - **Cardio & Distance Logging**: Track distance (km) and duration (seconds) with live pace calculation (`min/km`).
   - **Plate Loading & Barbell Calculator**: Visual breakdown of barbell sleeve plate arrangements.
   - **Data Portability**: CSV/XML import previews, JSON data export, and printable PDF routine sheets.

4. **Fault-Tolerant Offline Demo Mode**:
   - The Flutter mobile app can be evaluated immediately without Docker, PostgreSQL, MongoDB, or Firebase by selecting **"Continue in Offline Demo"**.

---

## Running the Application

### 1. Mobile App (Android Studio / Pixel Emulator)

```powershell
cd neurofit_app
flutter pub get
flutter run
```
*Choose **Continue in Offline Demo** for zero-dependency evaluation.*

### 2. Backend API (Native Windows Setup without Docker)

Ensure PostgreSQL (port `5432`) and MongoDB (port `27017`) are running locally:

```powershell
cd backend/fastapi
python -m pip install -r requirements.txt
$env:POSTGRES_DSN = Read-Host "Enter your private PostgreSQL connection string"
$env:MONGODB_URI = 'mongodb://127.0.0.1:27017/neurofit'
python -m uvicorn main:app --host 0.0.0.0 --port 8000
```

The Android Emulator connects to the local API automatically at `http://10.0.2.2:8000/api`.

## Redesigned mobile UI

The main app uses a persistent five-slot floating navigation bar:
**Home · Workouts · + Vision Coach · Activity · Profile**. Home, Workouts,
Activity and Profile are destinations; the center `+` opens Vision Coach as a
full-screen camera flow. Non-camera screens use the light design system with a
white canvas, dark surfaces and the single `#E8701A` accent. Vision Coach keeps
its dedicated dark translucent HUD over camera footage.

The Vision Coach registry covers **2,247 exercise entries** in three honest
capability tiers: **AI Live Form**, **Rep & Tempo**, and **Guidance Mode**. Pose
landmarks are provided on-device by the Google ML Kit pose detection plugin;
form rules and rep/hold tracking are implemented in pure Dart. Guidance Mode
does not claim camera-graded form.

Latest local automated verification: **159 Flutter tests** and **80 backend
unit tests** passed; Flutter analysis completed with 0 errors and warnings
(79 info-level lints remain). These checks do not verify physical-device camera
mirroring/rotation, real Health Connect permissions/data, or provider login.
Those checks are deferred to on-device QA.

## Android release packaging

The Android package ID is `com.janithlakshsiri.neurofit`. Register this exact
package as an Android app in Firebase project `neurofit-b526e`, then download
its Android `google-services.json` and replace
`neurofit_app/android/app/google-services.json`. The currently checked-in file
is registered for the previous package `com.example.neurofit_app`; the Google
Services Gradle plugin will reject it for the new package, and Firebase sign-in
will not work until the new configuration is installed. Update the Meta/Facebook
Android platform package and signing-key hashes to match as well.

Release signing uses the local, git-ignored files
`neurofit_app/android/app/neurofit-release.jks` and
`neurofit_app/android/key.properties`. Keep secure backups of both the keystore
and its credentials. Never commit either file. After Firebase configuration is
updated, build ABI-specific release APKs from `neurofit_app/` with:

```powershell
flutter build apk --release --split-per-abi
```
