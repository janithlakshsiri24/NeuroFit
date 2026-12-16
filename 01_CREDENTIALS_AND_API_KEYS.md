# NeuroFit Credentials and API Key Reference

**Audit date:** 15 December 2026
**Rule:** this file documents credential names and locations only. It intentionally contains no real keys, tokens, passwords, OAuth secrets, project identifiers or private key material.

## 1. Credential status summary

“Present” means the source/configuration slot exists. It does not prove that an external provider accepts the value, that a deployment has injected it, or that an end-to-end login/API call has been tested. Firebase Console screenshots supplied earlier showed Email/Password, Google and Facebook providers enabled. Facebook login still needs a real Facebook account/device flow for end-to-end verification. Apple provider console configuration was not confirmed.

| Credential | Service | Environment variable | Configuration location | Used by | Status |
| --- | --- | --- | --- | --- | --- |
| Firebase client API key and app identifiers | Firebase | None; generated client options | `neurofit_app/lib/firebase_options.dart`, `neurofit_app/android/app/google-services.json` | Flutter Firebase SDK | Client configuration present; public client values are not server secrets; provider/device behavior not fully verified |
| Firebase project ID | Firebase Admin | `FIREBASE_PROJECT_ID` | `backend/fastapi/training.env.example`; server runtime environment | FastAPI ID-token verification and passkey token creation | Required server setting; example is blank; deployment value unverified |
| Firebase Admin signing credential | Firebase Admin | `GOOGLE_APPLICATION_CREDENTIALS` or workload identity | External secret store / service account mounted only on trusted backend | Passkey login custom-token creation; Admin SDK | No service-account JSON found in source; not configured/verified here |
| PostgreSQL connection | PostgreSQL | `POSTGRES_DSN` | `backend/.env.example`; FastAPI process environment | FastAPI PostgreSQL pool | Required; template blank; no populated local `.env` found |
| PostgreSQL role/password/database | PostgreSQL | `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` | `backend/.env.example`; Docker Compose runtime | Local PostgreSQL container | Template only; password is a replacement placeholder |
| MongoDB connection | MongoDB | `MONGODB_URI` | `backend/.env.example`; FastAPI runtime | FastAPI MongoDB client | Example points to local development service; production URI not present |
| YouTube Data API key | Google Cloud / YouTube | `YOUTUBE_API_KEY` | `backend/.env.example`, `backend/fastapi/training.env.example`; optional Flutter `--dart-define` | FastAPI `/api/guidance/videos`; optional client playback configuration | Optional; placeholder only; live key not found/verified. Restrict API and quota. |
| AI coach provider key | Configured OpenAI-compatible provider | `COACH_API_KEY` | `backend/fastapi/training.env.example`; backend secret manager/runtime | FastAPI `/api/training/coach` and `/coach/chat` | Optional; blank template; no provider key present |
| AI coach provider/model URL | Configured OpenAI-compatible provider | `COACH_BASE_URL`, `COACH_MODEL` | `backend/fastapi/training.env.example`, Compose environment | FastAPI coach routes | Optional; development defaults only; production endpoint not verified |
| Internal form-analysis token | NeuroFit service-to-service | `FORM_ANALYSIS_INTERNAL_TOKEN` | Backend secret manager/runtime; Compose forwards it | `POST /api/form/analyze` | Optional but required to enable route; absent value makes route fail closed with 503 |
| Passkey relying-party settings | WebAuthn | `PASSKEY_RP_ID`, `PASSKEY_ORIGINS` | `backend/fastapi/training.env.example`; backend runtime | FastAPI passkey registration/login | Optional; blank examples; domain/origin setup not verified |
| Admin UID allowlist | Firebase user identifiers | `ADMIN_UIDS` | `backend/fastapi/training.env.example`; backend runtime | `GET /api/training/admin` | Optional; blank example; no secret value, but access-control configuration |
| Flutter API host | NeuroFit API | `NEUROFIT_API_BASE_URL` | Dart define; default in `neurofit_app/lib/config/constants.dart` | Flutter HTTP clients | Local emulator default; production HTTPS host not configured here |
| Android release signing key | Android signing | `NEUROFIT_KEYSTORE_PATH`, `NEUROFIT_KEYSTORE_PASSWORD`, `NEUROFIT_KEY_ALIAS`, `NEUROFIT_KEY_PASSWORD` | `neurofit_app/android/app/build.gradle`; keystore outside Git | Release APK signing | Configuration slot added; no keystore available or verified; release build now refuses missing credentials |
| TLS certificate/private key | Hosting provider / reverse proxy | Deployment-specific | Not in repository; configure at HTTPS ingress/hosting | Public API transport | Not present in app repository; production TLS deployment unverified |

## 2. API keys and third-party integrations

### Firebase client configuration

Firebase client configuration is shipped in the client app so Firebase SDKs can identify the project. Client API keys and app IDs are identifiers, not substitutes for server authorization. Restrict keys where supported and secure Firebase products with provider settings and security rules. The app uses Firebase Auth; no Firestore database dependency was found in the active architecture.

### YouTube Data API

- **Purpose:** optional search for exercise guidance videos, plus the backend assignment tool.
- **Implementation:** `backend/fastapi/app/routers/guidance.py`, `backend/fastapi/assign_tutorials.py`, and Flutter video/player services.
- **Variable:** `YOUTUBE_API_KEY`.
- **Setup:** enable YouTube Data API v3 for the owning Google Cloud project, create a key restricted to the needed API and backend usage, set it in the server environment, then restart FastAPI. Do not ship an unrestricted server key through Dart defines.
- **Current status:** code has a not-configured path; the example value is a placeholder. Live service behavior was not verified.

### Optional AI coach

- **Purpose:** draft coaching responses via an OpenAI-compatible chat-completions API.
- **Implementation:** `backend/fastapi/app/routers/training.py`.
- **Variables:** `COACH_BASE_URL`, `COACH_MODEL`, `COACH_API_KEY`, `COACH_REQUESTS_PER_MINUTE`.
- **Setup:** set the endpoint/model and provider credential in server-side secrets. For Docker, the endpoint must be reachable from the container. Never put this key in Flutter source or build defines.
- **Current status:** optional; template has no live credential; no provider call was verified.

### Form-analysis service credential

- **Purpose:** service-to-service protection for `POST /api/form/analyze`.
- **Implementation:** `backend/fastapi/app/routers/form_analysis.py`, header `X-Internal-Service-Token`.
- **Variable:** `FORM_ANALYSIS_INTERNAL_TOKEN`; configure a random high-entropy value at least 32 characters long in the backend secret manager and the trusted caller. The endpoint uses constant-time comparison and fails closed if not configured.
- **Current status:** no value is included in source/examples; Flutter does not call this route and the Node gateway is retired.

## 3. Access tokens and authentication

| Token/credential | How it is obtained and used | Renewal/expiry handling | Secret handling |
| --- | --- | --- | --- |
| Firebase ID token | Firebase Auth SDK issues it after email/password, Google, Apple or Facebook sign-in; Flutter sends it as `Authorization: Bearer …` to protected FastAPI routes | Firebase client SDK obtains refreshed ID tokens; backend verifies the token and revocation state | Do not log or persist token values. Never put them in URLs or Markdown. |
| Google/Facebook/Apple provider access credential | Provider SDK returns a credential that the app exchanges with Firebase Auth | Provider/Firebase SDK manages provider session renewal | Not stored by NeuroFit as a server secret. Provider App Secrets stay in provider/Firebase console configuration. |
| Firebase custom token for passkey login | FastAPI verifies a WebAuthn challenge/credential, then Firebase Admin creates a custom token for the credential's UID | Flutter exchanges it for a Firebase session; Firebase SDK manages subsequent ID-token refresh | Requires trusted Firebase Admin signing credentials on the backend; never embed the service-account private key in the app. |
| Passkey challenge | FastAPI creates a random, short-lived challenge in MongoDB; client signs through the platform authenticator | Challenge expires after three minutes and is consumed once | Challenge is not a reusable API secret; do not log credential payloads. |

No application JWT signing secret, cookie-signing secret, local password hash key, or server session cookie secret is required by the current architecture. Password verification is delegated to Firebase Auth. `JWT_SECRET` was removed from the retired Node example because no active source code reads it. The backend does not issue its own general-purpose JWTs.

## 4. Database configuration

### PostgreSQL

- **Database:** `neurofit`; profile table initialized by `backend/database/postgres/init.sql`.
- **Native development host/port:** configure `POSTGRES_HOST` / `POSTGRES_PORT`; provide the complete DSN in `POSTGRES_DSN` to FastAPI.
- **Docker Compose:** PostgreSQL service hostname is `postgres`; set `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, and a `POSTGRES_DSN` that uses that hostname in the ignored `backend/.env` file.
- **Production:** use a dedicated least-privilege database role, TLS where supported, network allowlists, backups and a managed secret store. Never copy the example password to production.

### MongoDB

- **Database:** `neurofit`.
- **Variable:** `MONGODB_URI`.
- **Native development:** local MongoDB URI in the example template.
- **Docker Compose:** FastAPI uses the internal Compose service name `mongodb`.
- **Production:** use an authenticated TLS URI from a secret manager and restrict network access.

The repository has no populated `.env` file. `backend/.env.example` contains placeholders/default local development settings only; `backend/fastapi/training.env.example` is an additional optional server settings template. Neither file should contain actual production credentials.

## 5. OAuth and provider setup

| Provider | Client code/config | Secret/redirect configuration | Status |
| --- | --- | --- | --- |
| Email/Password | `AuthService.signInWithEmail` / `signUpWithEmail`; Firebase Auth SDK | Firebase Console; password storage/hashing belongs to Firebase | Console shown enabled in supplied screenshot; end-to-end test not repeated in this audit |
| Google | `AuthService.signInWithGoogle`; Android Firebase config and Flutter Firebase options | Firebase/Google provider console, OAuth client settings and Android signing fingerprints | Console shown enabled in supplied screenshot; native/device flow not reverified |
| Facebook | `AuthService.signInWithFacebook`, account-link flow; Android `neurofit_app/android/app/src/main/res/values/strings.xml`, iOS `neurofit_app/ios/Runner/Info.plist` | Facebook App ID and Client Token are client configuration values; App Secret belongs only in Firebase Authentication's Facebook provider settings. Redirect/OAuth configuration is managed by Firebase/provider setup. | Native config slots are present; Firebase Console screenshot showed enabled. User has not completed a real-account end-to-end test. App Secret is not in repository. |
| Apple | `AuthService.signInWithApple` using Firebase `apple.com` provider | Apple Developer Services ID/key/team configuration and Firebase provider setup; private Apple key/secret stay in provider/Firebase consoles | Client code exists; console credentials and live login unverified |
| Passkeys | `AuthService` passkey calls; FastAPI WebAuthn routes | `PASSKEY_RP_ID`, `PASSKEY_ORIGINS`, associated domain/asset links and Firebase Admin signing credential | Optional implementation; not configured or device-verified here |

OAuth client IDs and public app identifiers can appear in platform client configuration. Provider client secrets/private keys may not. The code uses Firebase-managed OAuth flows; no separate application OAuth callback controller or custom redirect server was found.

## 6. Payments, cloud, certificates and other secrets

- **Payments:** no payment provider, public payment key, private payment key or webhook secret found in the active project.
- **Cloud services:** Firebase Auth is integrated. PostgreSQL/MongoDB are configured as local services/connection URIs; no AWS/Azure/GCP infrastructure credential or cloud-storage integration was found. The YouTube key is a Google Cloud API credential.
- **Private certificates:** no Firebase service-account JSON, private key, Android keystore or production certificate was found in the active source inventory.
- **Android signing:** `release` requires an external keystore path, store password, key alias and key password through the four `NEUROFIT_` environment variables above. Debug builds still use Android's debug key. Keep the keystore outside Git and back it up securely; a production release cannot be built here until the owner supplies it.
- **iOS signing:** Xcode project scaffolding exists, but signing team/provisioning is a local Xcode/developer-account responsibility and was not verified.
- **TLS:** no server certificate/private key is bundled. Terminate HTTPS at a trusted reverse proxy or managed host. Configure the production Flutter API base URL with HTTPS.
- **Firebase Admin:** ID-token verification uses Firebase Admin. Passkey login custom-token issuance requires a trusted signing identity (ADC/service-account credentials); mount or supply it only to the backend runtime.

## 7. Environment variable inventory

| Variable | Required? | Loaded by | Purpose |
| --- | --- | --- | --- |
| `POSTGRES_DSN` | Required by FastAPI startup | `backend/fastapi/main.py` | PostgreSQL connection |
| `MONGODB_URI` | Required for MongoDB operations | `backend/fastapi/main.py` | MongoDB connection |
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `POSTGRES_HOST`, `POSTGRES_PORT` | Local Compose/service config | Docker Compose / local setup | PostgreSQL role, password, database and host/port settings |
| `FIREBASE_PROJECT_ID` | Required for server token verification setup | FastAPI token verifier | Firebase Admin project selection |
| `CORS_ORIGINS` | Optional; local allowlist fallback exists | `backend/fastapi/main.py` | Comma-separated allowed origins |
| `FORM_ANALYSIS_INTERNAL_TOKEN` | Required only to enable internal form route | `backend/fastapi/app/routers/form_analysis.py` | Internal request authentication |
| `YOUTUBE_API_KEY` | Optional | Guidance API/assignment job | YouTube Data API access |
| `COACH_BASE_URL`, `COACH_MODEL`, `COACH_API_KEY`, `COACH_REQUESTS_PER_MINUTE` | Optional | Training coach router | Chat endpoint configuration and quota |
| `PASSKEY_RP_ID`, `PASSKEY_ORIGINS` | Optional until passkeys are configured | Passkey router | WebAuthn relying-party configuration |
| `GOOGLE_APPLICATION_CREDENTIALS` | Conditional for Admin custom-token signing | Firebase Admin SDK | Backend-visible credential file path; no service file is included |
| `ADMIN_UIDS` | Optional | Training admin route | Comma-separated Firebase UID allowlist |
| `NEUROFIT_API_BASE_URL` | Optional build define | `neurofit_app/lib/config/constants.dart` | Flutter API base URL |
| `NEUROFIT_KEYSTORE_PATH`, `NEUROFIT_KEYSTORE_PASSWORD`, `NEUROFIT_KEY_ALIAS`, `NEUROFIT_KEY_PASSWORD` | Required for Android release builds | `neurofit_app/android/app/build.gradle` | External Android signing identity; values are not stored in source |
| `YOUTUBE_API_KEY` Dart define | Optional and generally avoid for privileged key | Flutter compile-time constant | Client playback configuration; extractable from app package |

Python code reads environment variables with `os.getenv`; the FastAPI requirements do not include a `.env` loader. For native development, set variables in the process environment. Docker Compose reads `backend/.env` when invoked from `backend/` and forwards configured values to FastAPI. Flutter build values are passed with `--dart-define`. Do not store production `.env` files in Git.

## 8. Configure on another machine

1. Clone the `develop-01` source branch.
2. Copy `backend/.env.example` to ignored `backend/.env`; replace placeholder local database password and fill `POSTGRES_DSN` for the chosen local/Compose host.
3. Copy settings needed from `backend/fastapi/training.env.example` into the backend runtime environment. Set only services you plan to use.
4. Configure Firebase Android/iOS app registration and providers in their consoles. Keep Firebase client config in platform files, but keep Admin/provider private credentials server-side.
5. Install backend requirements, start PostgreSQL and MongoDB, then launch FastAPI.
6. Run Flutter with the local API default or an explicit `NEUROFIT_API_BASE_URL` define. Offline Demo remains usable without the API/Firebase.
7. For production, use a secret manager, HTTPS ingress, restricted database network access, API key restrictions, backups and release signing credentials.

For exact commands and application flow see [02_SYSTEM_ARCHITECTURE_AND_WORKFLOW.md](02_SYSTEM_ARCHITECTURE_AND_WORKFLOW.md).

## 9. Security handling and incident response

- Store live credentials in the hosting platform's secret manager or a local ignored `.env` file with restrictive filesystem permissions.
- Never put provider App Secrets, service-account JSON, database passwords, internal tokens, API tokens or signing keys in Flutter assets, `--dart-define`, Markdown, screenshots, logs or Git.
- `.gitignore` excludes `.env`, service-account JSON patterns, signing keystores and the local `Extra/` archive. Check `git status` and staged file names before each commit.
- If exposed, revoke/rotate the credential at its issuer (Firebase/provider console, Google Cloud, database host, model provider), update only the trusted server config, then redeploy and verify. Removing a value from a later commit does not invalidate it; purge Git history only under a separately reviewed plan.
- Do not paste credentials into chat. Report only the service, variable name and whether it is configured.
- This source scan found no private-key markers, provider-secret patterns, credentialed production database URIs, populated `.env` or service-account JSON in the active branch snapshot. It does not cover GitHub history, screenshots/OCR, remote secret stores or external provider consoles.
