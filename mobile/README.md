# FitVision mobile app

The Flutter mobile app connects to the Flask REST API (hosted on Render with
Supabase PostgreSQL in production) for account access, fitness profile setup,
exercise browsing, recurring Monday–Sunday workout planning, workout logging,
and progress tracking.

The progress dashboard tracks completed workouts, lifted training volume, and
per-exercise **lifting-weight** progression (it does not track body weight).

## Setup and run

Install Flutter, then run these commands from this directory:

```powershell
flutter pub get
flutter run
```

### API URL configuration (`FITVISION_API_URL`)

By default, the app connects to `http://10.0.2.2:5000/api` (the Android
emulator address for a local Flask API). Override it with `--dart-define`:

```powershell
# Local backend from desktop/web
flutter run --dart-define=FITVISION_API_URL=http://localhost:5000/api

# Local backend from a physical device on the same network
flutter run --dart-define=FITVISION_API_URL=http://<your-lan-ip>:5000/api

# Production backend hosted on Render (include /api)
flutter run --dart-define=FITVISION_API_URL=https://<your-render-service>.onrender.com/api
```

### Google Sign-In configuration (`GOOGLE_SERVER_CLIENT_ID`)

To enable Google Sign-In, pass your Google OAuth 2.0 **Web** client ID at run
or build time. It must match the `GOOGLE_CLIENT_ID` configured on the Flask
backend (locally or in Render):

```powershell
flutter run `
  --dart-define=FITVISION_API_URL=https://<your-render-service>.onrender.com/api `
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
```

Also register an Android OAuth client in Google Cloud Console for package
`com.fitvision.app.fitvision` with your signing keystore SHA-1 fingerprint.
Do not commit secrets or keystore credentials.

See the repository [README](../README.md) for local backend development,
Supabase PostgreSQL database setup, Render deployment, and migrations.

## Analyze and test

```powershell
flutter analyze
flutter test
```
