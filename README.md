# FitVision

FitVision is a university Software Engineering Lab project for personalized fitness workout planning and tracking. Its intended experience combines a Flutter mobile app with a Flask REST API and a MySQL database.

> **Development status:** The backend currently contains API modules for several core workflows. The Flutter app is still the starter counter demo and is not yet connected to the backend. See [Development status](#development-status) for details.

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

### Present in the backend code

- User registration and login with JWT authentication.
- Fitness profile fields for goals, experience level, and training days per week.
- Equipment selection and an exercise catalogue with filters.
- Rules-based workout plan generation using profile information, available equipment, and weekly training-day splits.
- Saving and retrieving plans, plus recording completed workouts and retrieving workout logs.
- Backend tests covering authentication, profile behavior, and workout-plan generation.

These are backend/API capabilities; they are not yet available through a completed FitVision mobile interface.

### Planned or incomplete

- FitVision mobile screens and navigation (authentication, home, profile, exercises, workouts, and progress).
- Connecting the Flutter app to the Flask API.
- A finished end-to-end workflow for profile setup, plan generation, workout completion, and progress review.
- Progress summaries or visualizations beyond retrieving workout logs.
- A documented database schema initialization and migration workflow.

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
│   │   ├── utils/
│   │   ├── widgets/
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

4. Ensure the MySQL database referenced by `DATABASE_URL` exists. Flask-Migrate is configured, but no migration files are currently checked into this repository; the database schema initialization process still needs to be established.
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

At this stage, running the mobile app displays the starter counter screen; the FitVision screens and backend integration are still planned.

## Development status

FitVision is under active development as a student lab project. The Flask backend and its tests provide an initial foundation for authentication, profiles, exercise selection, rule-based plan generation, and workout logging. The Flutter project structure exists, but its entry point remains the default counter example. Mobile implementation, API integration, database schema setup, and end-to-end verification remain outstanding.

## Team

| Team member | GitHub profile |
| --- | --- |
| [Member 1 name] | [GitHub profile URL] |
| [Member 2 name] | [GitHub profile URL] |
