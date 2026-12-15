# NeuroFit

NeuroFit is an advanced fitness-coaching mobile ecosystem combining real-time on-device computer vision pose analysis, physiological recovery readiness scoring, an offline-first training subsystem, and adaptive workout recommendations.

---

## Architecture & Subsystems

```
┌───────────────────────────────────────────────────────────────┐
│                    Flutter Client (Mobile)                    │
│   • On-device Google ML Kit MediaPipe Pose (33 keypoints)     │
│   • Recovery Readiness Engine (HRV, Sleep, RHR, Stress)       │
│   • Embedded YouTube Video Guidance with Android PiP          │
│   • Offline-First Training Engine (CRDT/Append-only sync)     │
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
│   • /api/coach      : Optional AI Coach drafting              │
└───────────────────┬───────────────────────┬───────────────────┘
                    │                       │
                    ▼                       ▼
      ┌─────────────────────────┐ ┌─────────────────────────┐
      │   PostgreSQL Database   │ │    MongoDB Database     │
      │  Structured user        │ │  Time-series workout    │
      │  profiles & auth keys   │ │  sessions, readiness    │
      └─────────────────────────┘ └─────────────────────────┘
```




## Specialized Documentation & Guides

- [TRAINING_IMPLEMENTATION.md](file:///c:/Users/user/Desktop/NeuroFit/TRAINING_IMPLEMENTATION.md): Deep-dive into the offline training subsystem, exercise provenance (1,324 datase
t records), 1RM math, superset ordering, and progression charts.
- [AUTH_SETUP.md](file:///c:/Users/user/Desktop/NeuroFit/neurofit_app/AUTH_SETUP.md): Firebase Authentication, OAuth providers (Google, Apple, Facebook), and passkey domain association setup.
- [YOUTUBE_PLAYBACK.md](file:///c:/Users/user/Desktop/NeuroFit/backend/fastapi/YOUTUBE_PLAYBACK.md): YouTube iframe player integration, Picture-in-Picture constraints, and batch tutorial assignment pipeline (`assign_tutorials.py`).

---

## Key Features

1. **AI Vision Coach (`neurofit_app/lib/screens/vision_coach`)**:
   - 33-point body keypoint tracking with throttled real-time camera inference (10 FPS).
   - Biomechanical angle calculation, rep cadence timing, and posture correction feedback for squats, push-ups, and planks.

2. **Physiological Recovery Engine (`neurofit_app/lib/providers/health_provider.dart`)**:
   - Composite scoring combining HRV, sleep duration, resting heart rate, and stress.
   - Dynamically scales workout intensity recommendations.

3. **Advanced Offline Training Subsystem (`neurofit_app/lib/training`)**:
   - **1,324 Exercise Catalog** bundled locally from the MIT-licensed exercises-dataset.
   - **Interactive Progression Charts** ([progression_chart.dart](file:///c:/Users/user/Desktop/NeuroFit/neurofit_app/lib/training/progression_chart.dart)): High-DPI canvas charts for estimated 1RM growth, session volume curves, and bodyweight tracking.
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
