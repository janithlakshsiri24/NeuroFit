# NeuroFit sign-in setup

## Implemented

Email/password registration and login, password reset email, verification email and resend, Google/Apple/Facebook Firebase OAuth flows, persisted Firebase session restoration, reliable sign-out, explicit offline demo, passkey registration and login with server verification, and authenticated profile/history endpoints.

Failed provider logins never create demo accounts. Offline demo is local-only and explicitly selected. Account security is accessible from the shield button on Profile. Signing out removes navigation history. The app starts by restoring a Firebase account and opening Home or onboarding as appropriate.

## Required console settings

Existing Firebase project: neurofit-b526e; Android package: `com.janithlakshsiri.neurofit`.

After the Android package ID change, add a new Android app with this exact
package name in Firebase Console → Project settings → Your apps. Download the
new app's `google-services.json` and replace
`android/app/google-services.json`. The current repository file is still tied to
`com.example.neurofit_app`; the Google Services Gradle plugin will fail to
generate resources for the new package until the matching Firebase app config
is installed. Re-add the release signing SHA-1 and SHA-256 fingerprints in
Firebase after the release keystore is available, then download the config
again if Firebase requests it.
The generated local release certificate fingerprints are:

- SHA-1: `F6:FB:F3:C6:1F:AF:C7:87:AC:7A:2F:3C:82:D9:A8:C2:DA:41:DF:FC`
- SHA-256: `F3:AF:05:F2:96:1E:D3:22:F8:77:16:68:75:B2:F5:04:BB:24:22:91:66:9E:44:75:59:E0:C1:A8:12:99:52:4C`

Add both fingerprints to the newly registered Android app in Firebase before
testing Google sign-in from a release-signed build. Keep the keystore private;
these fingerprints identify its public certificate and are not the keystore
password.

In Firebase Console → Authentication → Sign-in method, enable Email/Password and Google. Register the Android signing SHA-1 and SHA-256 fingerprints in Project settings, then download an updated google-services.json if Firebase changes the OAuth configuration. Apple requires its developer team/service/key setup in Firebase; Facebook requires its developer App ID and secret and Firebase's OAuth redirect URI. These are external account settings; source changes alone cannot enable providers.

Use FIREBASE_PROJECT_ID=neurofit-b526e in the FastAPI process environment before restarting uvicorn. Profile requests now require Firebase ID tokens. Keep service-account credentials private; custom-token passkey login requires a backend signing credential via GOOGLE_APPLICATION_CREDENTIALS.

## Passkeys (disabled during local development)

Set PASSKEY_RP_ID to the domain only, and PASSKEY_ORIGINS to allowed HTTPS origins plus the Android android:apk-key-hash origin of the signed app. Serve /.well-known/assetlinks.json on that HTTPS domain with the Android package and correct SHA-256 signing fingerprint. Configure the Android app's associated domain according to the passkeys package documentation. Register a passkey from Account security while signed in, then use the login screen passkey button.

Without these settings, the server returns a configuration message before opening a passkey ceremony. Never set wildcard origins or trust a client-provided UID.

## Validation limits

Dart static analysis and Python module-import checks are used for code integration. No real user credentials were entered, no verification/reset emails were sent by the agent, and no emulator login flows were tested. Console/provider configuration and actual-device behavior must be checked before calling every method operational.
