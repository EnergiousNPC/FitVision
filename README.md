# FitVision

FitVision is a university Software Engineering Lab project for personalized fitness workout planning and tracking. Its intended experience combines a Flutter mobile app with a Flask REST API and a MySQL database.

> **Development status:** FitVision has a Flutter interface for authentication, profile setup, exercise browsing, workout plans, workout completion, and progress history. The mobile app connects to the Flask API; see [Development status](#development-status) for remaining work.

## Technology and tools

| Area | Technology |
| --- | --- |
| Mobile frontend | Flutter (Dart) |
| Backend | Python, Flask REST API |
| Database | MySQL Community Server (SQLAlchemy with PyMySQL) |
| API testing | Postman |
| UI design | Figma |
| Version control | Git and GitHub |

## Current functionality

### Backend

- User registration and login with JWT authentication.
- Fitness profiles with goals, experience level, training days, session duration, and equipment.
- Equipment selection and an exercise catalogue with filters.
- Rules-based workout plan generation using profile information, available equipment, and weekly training-day splits.
- Saving and retrieving plans, plus recording completed workouts and retrieving workout logs.
- Database migrations and backend tests for authentication, profiles, exercise selection, and workout planning.

### Mobile app

- Account registration and sign-in, fitness profile setup and synchronization,
  plus authenticated saved-profile loading from `GET /api/profile` with JWT.
  Backend values populate the form; saved local preferences are used when
  there is no authenticated session or server loading fails.
- Exercise library with muscle, difficulty, and equipment filters, plus exercise details.
- Workout plan generation and viewing.
- Workout session completion with per-set tracking, duration, and optional notes.
- Progress dashboard with workout history, current-week and duration totals,
  set-derived training volume, and per-exercise weight trends.

### Planned or incomplete

- Persistent sign-in/session restoration and a sign-out flow.

AI, computer vision, body analysis, and medical diagnosis are not included features.

## Repository structure

```text
FitVision/
├── backend/
│   ├── app/
│   │   ├── models/
│   │   ├── routes/
│   │   ├── services/
│   │   ├── utils/
│   │   ├── config.py
│   │   └── extensions.py
│   ├── seed/
│   │   └── seed_exercises.py
│   ├── tests/
│   │   ├── test_auth.py
│   │   ├── test_profile.py
│   │   └── test_workout_engine.py
│   ├── .env.example
│   ├── requirements.txt
│   └── run.py
├── mobile/
│   ├── android/
│   ├── ios/
│   ├── lib/
│   │   ├── models/
│   │   ├── screens/
│   │   │   ├── auth/
│   │   │   ├── exercises/
│   │   │   ├── home/
│   │   │   ├── profile/
│   │   │   ├── progress/
│   │   │   └── workouts/
│   │   ├── services/
│   │   ├── data/
│   │   ├── utils/
│   │   └── main.dart
│   ├── assets/
│   │   ├── icons/
│   │   └── images/
│   ├── test/
│   ├── linux/
│   ├── macos/
│   ├── web/
│   ├── windows/
│   └── pubspec.yaml
├── .gitignore
└── README.md
```

## Setup

### Backend (Windows PowerShell)

1. Install Python and MySQL Community Server.
2. From the repository root, create and activate a virtual environment and install the listed dependencies:

   ```powershell
   cd backend
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

3. Create a local environment file from the supplied template:

   ```powershell
   Copy-Item .env.example .env
   ```

   Edit `.env` for your local MySQL database and secret values. The template values are examples, not production credentials. Do not commit `.env`.

4. Ensure the MySQL database referenced by `DATABASE_URL` exists, then apply the checked-in schema migration:

   ```powershell
   python -m flask --app run db upgrade
   ```

5. Start the development server from the `backend/` directory:

   ```powershell
   python run.py
   ```

The backend test configuration uses an in-memory SQLite database, so the existing tests do not require a MySQL server:

```powershell
python -m pytest
```

### Mobile app

Install the Flutter SDK, then from the repository root run:

```powershell
cd mobile
flutter pub get
flutter run
```

To run the current Flutter widget test:

```powershell
flutter test
```

The app starts at the sign-in screen. Configure `FITVISION_API_URL` at build time if the API is not reachable at the Android emulator default (`http://10.0.2.2:5000/api`).

## Development status

FitVision is under active development as a student lab project. The Flutter app uses the Flask API for account access, profile sync, exercise browsing, plan generation, workout logging, and progress analysis. Remaining work includes secure persistent authentication, a sign-out flow, and end-to-end validation against a configured MySQL deployment.

## Team

| Team member | GitHub profile |
| --- | --- |
| [Member 1 name] | [GitHub profile URL] |
| [Member 2 name] | [GitHub profile URL] |
