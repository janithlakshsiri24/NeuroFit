# NeuroFit environment and credentials setup

This file documents configuration names and safe setup locations. It intentionally contains no live credentials. Copy the relevant example file, fill values on your own machine or deployment secret manager, and never commit the filled file.

## Backend environment

Templates:

- `backend/.env.example` — database connection values and YouTube key placeholder.
- `backend/fastapi/training.env.example` — Firebase project, passkeys, admin allowlist, and optional AI coach settings.

The FastAPI service reads these environment variables:

| Variable | Purpose |
| --- | --- |
| `POSTGRES_DSN` | PostgreSQL connection string. Use a private database user/password. |
| `MONGODB_URI` | MongoDB connection string. Keep production credentials private. |
| `FIREBASE_PROJECT_ID` | Firebase project used to verify Firebase ID tokens. |
| `CORS_ORIGINS` | Comma-separated allowed web origins. |
| `FORM_ANALYSIS_INTERNAL_TOKEN` | Optional internal credential for form-analysis endpoint protection. |
| `PASSKEY_RP_ID`, `PASSKEY_ORIGINS` | WebAuthn relying-party ID and allowed origins when passkeys are configured. |
| `ADMIN_UIDS` | Comma-separated Firebase UIDs allowed to use admin-only features. |
| `COACH_BASE_URL`, `COACH_MODEL`, `COACH_API_KEY` | Optional OpenAI-compatible coach endpoint, model, and provider credential. |
| `COACH_REQUESTS_PER_MINUTE` | Per-user coach request limit. |
| `YOUTUBE_API_KEY` | YouTube Data API key used by the backend. Restrict it in Google Cloud. |

Run locally from `backend/fastapi` after installing `requirements.txt`:

```powershell
$env:POSTGRES_DSN = Read-Host "Enter your private PostgreSQL connection string"
$env:MONGODB_URI = 'mongodb://localhost:27017/neurofit'
$env:FIREBASE_PROJECT_ID = 'YOUR_FIREBASE_PROJECT_ID'
python -m uvicorn main:app --host 127.0.0.1 --port 8000
```

Set optional values only when using the related feature. For production, configure secrets in the hosting provider's secret manager rather than shell history or source files.

## Flutter build configuration

The app reads:

- `NEUROFIT_API_BASE_URL` — backend API base URL.
- `YOUTUBE_API_KEY` — optional client-side YouTube playback configuration.

Pass build-time values with Dart defines, for example:

```powershell
flutter run --dart-define=NEUROFIT_API_BASE_URL=http://10.0.2.2:8000/api
```

Do not put private server keys in Dart defines; values shipped in a mobile app can be extracted. Keep privileged API credentials on the backend.

## Firebase and social sign-in

- Firebase client configuration belongs in the platform configuration generated for the Firebase project (Android `google-services.json`, iOS `GoogleService-Info.plist`, and the app's generated Dart Firebase options). These are client identifiers/configuration, not server credentials; still configure Firebase API-key restrictions and secure Firebase services with rules.
- Firebase Admin service-account JSON is a private server credential. Keep it outside the repository and configure its path through `GOOGLE_APPLICATION_CREDENTIALS` only on a trusted backend host.
- Facebook App ID and Client Token are client configuration. Configure the Facebook App Secret only in Firebase Authentication's Facebook provider settings; never add it to Flutter, Git, or this document.
- Google/Apple/Facebook provider setup and redirect configuration are managed in Firebase Console and the corresponding provider consoles. Private client secrets stay in Firebase/provider secret settings.

## Before committing

Check that no local `.env`, service-account JSON, signing keystore, or populated secret file is staged. The root `.gitignore` excludes common local secrets and build output. If a credential was committed or shared publicly, revoke/rotate it at its provider; deleting it from the latest commit alone does not invalidate it.
