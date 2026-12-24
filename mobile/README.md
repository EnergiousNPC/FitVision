# FitVision mobile app

The Flutter app provides account access, fitness profile setup, exercise
browsing, workout planning and completion, and progress history.

## Run

Install Flutter, then run these commands from this directory:

```powershell
flutter pub get
flutter run
```

By default, the app connects to `http://10.0.2.2:5000/api`, the Android
emulator address for a Flask API running on the development machine. Override
it for another device or host with a Dart define:

```powershell
flutter run --dart-define=FITVISION_API_URL=http://localhost:5000/api
```

Start and configure the backend before signing in. See the repository
[README](../README.md) for backend setup and database migrations.

## Test

```powershell
flutter test
```
