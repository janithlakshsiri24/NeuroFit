# NeuroFit: Complete Functions, Features, and Current Status

**Audit snapshot:** 16 December 2026  
**Sources:** `Proposal.pdf` and `Interim Report_E248337.pdf`, compared with the current `develop-02` system audit. The documents describe intended behavior; claims in them are not proof that a feature is implemented or verified.

**Status key:** **Implemented** means relevant code and/or automated coverage exists. **Partial** means part of the described behavior exists or its end-to-end flow needs verification. **Missing / unverified** means the documents call for it, but current evidence does not establish it.

## 1. Main product workflow: the closed loop

NeuroFit is intended to turn a user's health and training data into an adapting workout plan, coach the user during exercise, and use workout outcomes to inform later recommendations:

1. The user creates a profile and enters fitness goals.
2. The app reads available recovery signals from a connected health source.
3. It calculates a daily Readiness Score and recommends training intensity.
4. It recommends or adjusts a workout for the user.
5. The user logs and performs the workout, with exercise guidance and camera-based form cues where supported.
6. The app saves the workout and displays progress.
7. Training outcomes inform later plans and readiness decisions.

**Current status:** Most components exist, but the complete loop has not been verified end to end on a real device with live health data and backend storage. Training history still spans legacy and newer storage paths.

## 2. Complete feature inventory

| Feature area | Functions and features described | Current system status |
|---|---|---|
| Account and sign-in | Register and sign in; manage a user identity; use email/password and social providers. The current app also contains passkey-related code. | **Partial.** Firebase Auth and email, Google, Facebook, Apple, and passkey code exist. Provider configuration and real-device sign-in are not all verified. Facebook login has not been proven end to end; Apple setup was not confirmed. |
| Onboarding and profile | Enter personal details such as age, height, weight, experience, goals, and preferences. | **Implemented / partial.** Onboarding and profile flows exist. How completely those fields influence recommendations needs verification. |
| Fitness goals and preferences | Configure goals such as strength, endurance, weight loss, or general health; experience; equipment; injuries; preferred workout duration/style; weekly frequency; activity targets; and posture focus. | **Partial.** Goal/profile and fitness-target interfaces exist. The proposal's full set of inputs is not proven to drive every recommendation. |
| Health-data connection | Synchronize wearable data through Google Health Connect and normalize information from compatible device ecosystems. Proposed signals include HRV, resting HR, sleep stages/duration, respiratory rate, active energy, and other physiological measures. | **Partial.** Android Health Connect reads HRV, resting heart rate, and sleep. Other proposed signals are not established in the current scorer. iOS HealthKit support is not implemented. |
| Readiness calculation | Produce a daily 0–100 score and recovery category from health signals; use it to guide training intensity. | **Implemented as a heuristic.** Missing signals are reported and excluded rather than silently treated as measurements. This is not a trained or physiologically validated prediction model. |
| Recovery recommendations | Recommend high-intensity, moderate, active-recovery, or mobility-focused training; explain why the plan changed. | **Partial.** Readiness-based intensity recommendations and plan substitution logic exist. The proposal's full set of recovery categories, guided breathing, and personalized explanations is not all verified. |
| Personalized workout planning | Use readiness, goals, experience, equipment, injury notes, schedule, preferences, and workout history to choose suitable sessions. Rank templates by goal fit, variety, equipment, duration, and progressive overload. Learn from completed or abandoned workouts and user satisfaction. | **Partial.** Workout recommendations and weekly plan recalibration exist. Completed sessions can be preserved and substitutions explained. The proposal's machine-learning personalization from longitudinal outcomes and subjective satisfaction is not implemented or evidenced. |
| Safety rules for plans | Prevent high-intensity work below a critical readiness threshold and substitute recovery or mobility work. | **Partial.** Readiness-driven plan changes exist, but proposal-specific thresholds and their full safety behavior need verification against the current rules and active weekly plan. |
| Workout catalog and guidance | Browse/select exercise routines and workout templates; view instructions or exercise guides; filter exercises by category. | **Implemented in part.** Catalog, category filtering, exercise-preview and guide assets exist. |
| Workout logging | Record sessions, exercises, sets, repetitions, weights, duration, exertion, and related performance data. | **Implemented.** Workout logging and local operation-based storage exist. The canonical history migration is unfinished. |
| Timers and workout controls | Start and control an exercise session, including countdown/rest timing. The Interim Report also describes camera and audio-guidance startup. | **Partial.** Timer behavior has automated tests. The report's camera/audio session flow should not be assumed verified just because it is described in the report. |
| AI Vision Coach | Use the phone camera and pose estimation to track body landmarks; calculate joint angles, symmetry, depth, and movement patterns; detect form errors such as insufficient depth or knee tracking problems. | **Partial.** Camera/pose code and unit-tested 2D rules exist for supported movements. Real camera behavior, breadth of supported exercises, and accuracy on real people remain unverified. |
| Live form cues and repetition counting | Give immediate, clear corrective cues during exercises; count repetitions; pause or guide the user if pose visibility/confidence is poor. | **Partial.** Rep counting, visibility handling, framing guidance, and several movement-specific rules exist. Labeled-video validation and real-device performance are missing. |
| YouTube video guidance | Find instructional tutorials and match them to exercises or detected form errors; embed playback in the app. | **Partial.** Embedded YouTube playback and video guidance/lookup code exist. Real playback and Android picture-in-picture need device testing; iOS picture-in-picture is not implemented. Matching a detected form error directly to a specific tutorial is not established as a complete app flow. |
| Workout summaries and analytics | Show completed sessions, duration, heart-rate response, calories/energy, form observations, historical trends, and movement breakdowns. | **Partial.** Progress/history screens and trend data exist. The proposal's detailed summaries, joint-alignment percentages, and pose-history reporting are not all established. |
| Readiness and training dashboard | Display readiness, current plan, historical performance, and progress charts. | **Implemented in part.** Dashboard/progress UI and readiness data exist; consistency of all metrics depends on completing the training-history consolidation. |
| Offline use and synchronization | Continue locally when backend services are unavailable, save activity, and synchronize later. | **Implemented in part.** Offline/demo behavior and local SQLite operation storage exist, with sync/retry/conflict handling. Cross-device and prolonged-disconnection behavior still needs broader verification. |
| Notifications | The proposal mentions workout reminders, recovery alerts, and milestone achievements, with Firebase Cloud Messaging described as a possible future adapter. | **Partial / unverified.** Local notification dependencies and training notification code exist. The proposal's full push-notification service and all reminder types are not established. |
| Privacy controls | Explain data collection, obtain consent, allow data export/deletion, and process camera frames on-device. | **Partial.** Consent, export, deletion, and on-device pose-processing code exist. End-to-end deletion and recovery from partial failures need testing. Raw camera-frame handling should be verified on device. |
| Backend APIs | Provide APIs for profiles, workout/readiness data, synchronization, form analysis, video guidance, and supporting services. | **Implemented in part.** FastAPI routes exist; important user-data writes use Firebase identity and ownership checks. Live deployment and full app-to-API integration are not verified. |
| Databases and history | Proposal describes PostgreSQL for structured profiles, goals, templates, subscriptions, and audit records; MongoDB for biometric time-series and pose telemetry. | **Partial.** Current PostgreSQL schema has a `users` table. MongoDB holds several workout/readiness/training/privacy-related collections. The report's proposed biometric, recovery, pose-log, and schedule tables are not all present as described. |
| Real-time backend communication | Proposal and Interim Report describe a Node.js gateway and WebSocket pose-feedback channel. | **Not working as described.** The Node gateway is retired, and the Flutter WebSocket service is not integrated into the app. Current pose rules run on the client; the form-analysis route is separately protected and is not called by Flutter. |
| Admin and operational features | The architecture describes administrative records, audit logs, rate limits, scalable services, and service monitoring. | **Partial / unverified.** Some admin/audit and rate-limit code exists. Production monitoring, scaling, backup/restore, and deployment operations are not established. |

## 3. AI, personalization, and performance claims

The Proposal describes a **hybrid adaptive engine**: deterministic safety rules plus a machine-learning layer that learns which sessions users complete, abandon, enjoy, and recover from. It also describes a **Readiness Score predictor** and an **overtraining-risk classifier**.

The current system has readiness and workout logic, but available evidence supports a **heuristic scorer and rule-based form proxies**, not the claimed trained prediction models. The proposal's reported vision metrics, FPS/latency figures, and automated-run results should be treated as targets or unverified claims unless supported by reproducible data, scripts, and test artifacts.

## 4. Security, privacy, and ethical requirements

The documents call for:

- Encryption of health data in transit and at rest.
- Least-privilege access between services.
- Clear privacy disclosure and user consent.
- User control over data sharing.
- On-device camera processing, with no raw video sent to the server.
- Data export and account deletion.
- A clear wellness-not-medical disclaimer.
- Avoiding public leaderboards, calorie-deficit features, and streak pressure that could encourage unsafe behavior.

**Current status:** Authentication, ownership checks, consent, export/deletion, and local pose-processing code provide a foundation. Production TLS/deployment configuration, at-rest encryption, comprehensive consent controls, a visible wellness disclaimer, and complete deletion verification remain gaps or require confirmation.

## 5. Non-functional requirements

The Interim Report lists these requirements in addition to user-facing features:

1. **Low processing latency** for camera inference and cues.
2. **Data security and privacy** for biometric and camera information.
3. **Reliability** during concurrent API and synchronization use.
4. **Interoperability** with health platforms and wearable brands.
5. **Database scalability** for growing health and pose histories.
6. **Hardware compatibility** across standard phones and cameras.
7. **Usability and clarity** for readiness and coaching messages.
8. **Portability** across mobile platforms.

These are **not all verified**. Android debug builds and automated tests do not demonstrate production latency, scale, iOS health support, device compatibility, or reliable behavior under real network conditions.

## 6. Testing and evaluation the documents call for

The documents propose unit, integration, AI-accuracy, performance, and user-acceptance testing. Examples include testing the morning health-sync-to-plan flow, pose feedback, video matching, image/lighting variations, form-error precision/recall, readiness against workout outcomes, and user trust/usability.

**Current recorded evidence:** 55 Flutter tests and 27 backend tests passed; Flutter analysis had no errors or warnings; an Android debug APK built. Real-device validation, a labeled pose dataset, readiness outcome validation, live database/API verification, and participant usability studies are not established by those results.

## 7. Future or optional features in the Proposal

These are described as future enhancements or optional architecture, not as complete current requirements:

- Predictive nutrition: personalized macro targets and meal suggestions.
- Multi-person or group pose tracking and MediaPipe Holistic.
- Opt-in social or coaching circles.
- Firebase Cloud Messaging for reminders, recovery alerts, and milestones.
- Larger-scale deployment and a managed time-series database.
- Subscription tiers and associated commercial infrastructure.

## Overall status

The complete target is broader than the currently verified 75–80% implementation. The largest differences are **validated personalization**, **full health-signal coverage**, **real-device camera and video testing**, **persistent form history**, **one consistent workout-history store**, **the proposed WebSocket/backend flow**, and **production-grade privacy and operations**. The current system has meaningful implementations across most core areas, but several report features remain partial, unverified, or future scope.
