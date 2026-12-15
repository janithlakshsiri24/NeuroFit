# Firebase Authentication setup

NeuroFit uses Firebase for mobile authentication only. Profile records are synchronized to PostgreSQL through FastAPI; workout and readiness history are synchronized to MongoDB through FastAPI. Firestore is not part of the selected storage architecture.

The existing platform configuration targets Firebase project `neurofit-b526e`; Android configuration is in `android/app/google-services.json` and Dart options are in `lib/firebase_options.dart`.

## Enable sign-in

In the Firebase console, enable Email/Password and any desired OAuth providers under **Authentication → Sign-in method**. Google sign-in on Android may also require adding the app's SHA fingerprints in Firebase project settings.

If Firebase is unavailable, use **Continue in Offline Demo** on the sign-in screen. That profile is local-only and no Firebase or backend account is required.

## Required local API

The FastAPI service accepts profile/session/recovery sync and stores the records in PostgreSQL/MongoDB. See the root README to install/configure those local services and start FastAPI. The Android emulator API base is `http://10.0.2.2:8000/api`.
