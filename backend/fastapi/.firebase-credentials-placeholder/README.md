Placeholder so the Firebase credential mount resolves when no service-account
key is configured. Set FIREBASE_CREDENTIALS_FILE in backend/.env to the host
path of a real key, and GOOGLE_APPLICATION_CREDENTIALS to its container path
(/run/secrets/firebase/<filename>). Never commit a key.
