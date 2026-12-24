# FitVision

FitVision is a university Software Engineering Lab project for personalized fitness workout planning and tracking. It combines a Flutter mobile app with a Flask REST API hosted on Render and backed by a Supabase PostgreSQL database in production.

> **Development status:** FitVision has a Flutter interface for authentication (email/password and Google Sign-In), profile setup, exercise browsing, workout plans, workout completion, and progress tracking. The mobile app connects to the Flask API; see [Development status](#development-status) for remaining work.

## Technology and tools

| Area | Technology |
| --- | --- |
| Mobile frontend | Flutter (Dart) |
| Backend | Python, Flask REST API (served with Gunicorn in production) |
| Production database | Supabase PostgreSQL (SQLAlchemy with `psycopg2-binary`) |
| Local development database | Local MySQL (`PyMySQL`, default fallback) or local PostgreSQL via `DATABASE_URL`; automated tests use in-memory SQLite |
| Production backend hosting | Render |
| Authentication | JWT (`Flask-JWT-Extended`) and optional Google Sign-In (`google-auth`) |
| API testing | Postman |
| UI design | Figma |
| Version control | Git and GitHub |

## Current functionality

### Backend

- User registration and login with JWT authentication, plus optional Google Sign-In (`POST /api/auth/google`).
- Fitness profiles with goals, experience level, training days, session duration, and equipment.
- Equipment selection (8 seeded equipment types plus bodyweight exercises) and an exercise catalogue with filters.
- Rules-based workout plan generation using profile information, available equipment, and recurring Monday–Sunday training-day splits.
- Saving and retrieving plans, plus recording completed workouts and retrieving workout logs.
- Database migrations (`Flask-Migrate`) and backend tests for authentication, profiles, exercise selection, and workout planning.

### Mobile app

- Account registration, email/password sign-in, and Google Sign-In.
- Fitness profile setup and synchronization across all 8 equipment types, plus authenticated saved-profile loading from `GET /api/profile` with JWT. Backend values populate the form; saved local preferences are used when there is no authenticated session or server loading fails.
- Exercise library with muscle, difficulty, and equipment filters, plus exercise details.
- Workout plan generation and a recurring Monday–Sunday weekly workout schedule (not date-specific appointments).
- Workout session completion with per-set tracking, duration, and optional notes.
- Progress dashboard with workout history, current-week and duration totals, set-derived lifted training volume, and per-exercise **lifting-weight** progression trends (not body-weight tracking).

### Planned or incomplete

- Persistent sign-in/session restoration and a sign-out flow.

AI, computer vision, body analysis, body-weight tracking charts, and medical diagnosis are not included features.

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
│   ├── migrations/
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

## Local development setup

### Backend (Windows PowerShell)

1. Install Python and a local database (MySQL Community Server or PostgreSQL).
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

   Edit `.env` with your local values. Do **not** commit `.env` or use production credentials locally.

   - `FLASK_ENV=development`
   - `SECRET_KEY=<local-random-string>`
   - `JWT_SECRET_KEY=<local-random-string>`
   - `DATABASE_URL=<local-db-url>` — for example:
     - Local MySQL: `mysql+pymysql://<user>:<password>@localhost/fitvision_db`
     - Local PostgreSQL: `postgresql://<user>:<password>@localhost:5432/fitvision_db`
     - Local SQLite (quick local check): `sqlite:///fitvision_dev.db`
   - `GOOGLE_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com` *(optional for local email/password testing)*

   If `DATABASE_URL` is omitted in development mode, `config.py` falls back to a default local MySQL connection string.

4. Ensure your local database exists, then apply the checked-in schema migrations and seed the equipment and exercise catalogue:

   ```powershell
   python -m flask --app run db upgrade
   python -m seed.seed_exercises
   ```

   The seed script is idempotent and safe to run multiple times.

5. Start the local development server from `backend/`:

   ```powershell
   python run.py
   ```

The backend test configuration uses an in-memory SQLite database, so automated tests do not require MySQL or PostgreSQL:

```powershell
python -m pytest
```

### Mobile app (Flutter)

Install the Flutter SDK, then from the repository root run:

```powershell
cd mobile
flutter pub get
flutter run
```

By default, the app calls `http://10.0.2.2:5000/api` (the Android emulator address for a Flask server running on your computer). Override it with `--dart-define=FITVISION_API_URL=...`:

```powershell
# Physical device on your local network (replace with your PC's LAN IP)
flutter run --dart-define=FITVISION_API_URL=http://<your-lan-ip>:5000/api

# Desktop / web talking to a local backend
flutter run --dart-define=FITVISION_API_URL=http://localhost:5000/api

# Production backend hosted on Render (include the /api suffix)
flutter run --dart-define=FITVISION_API_URL=https://<your-render-service>.onrender.com/api
```

To analyze and test the Flutter app:

```powershell
flutter analyze
flutter test
```

## Production deployment

Production uses **Supabase PostgreSQL** for the database and **Render** for hosting the Flask backend. Never commit passwords, secret keys, connection strings, or private environment values to Git.

### 1. Supabase PostgreSQL database

1. Create a Supabase project and open **Connect** / **Database settings** to copy your PostgreSQL connection string (do not paste real credentials into docs or source code).
2. Configure SQLAlchemy with SSL enabled (for example, append `?sslmode=require` if required by your connection string):
   - Format: `postgresql://<db-user>:<db-password>@<supabase-host>:<port>/<db-name>?sslmode=require`
   - For running migrations (`flask db upgrade`), prefer the direct or session-mode connection string if your environment supports it.
3. Apply migrations and seed the exercise/equipment catalogue once against the production database from a trusted shell with `FLASK_ENV=production` and `DATABASE_URL` set in your environment (along with temporary/configured `SECRET_KEY` and `JWT_SECRET_KEY`):

   ```powershell
   cd backend
   python -m flask --app run db upgrade
   python -m seed.seed_exercises
   ```

### 2. Render backend hosting

1. Create a **Web Service** on Render connected to this repository.
2. Configure the service:
   - **Root Directory:** `backend`
   - **Build Command:** `pip install -r requirements.txt`
   - **Start Command:** `gunicorn run:app`
   - **Health Check Path:** `/api/health`
3. Set these environment variables in the Render dashboard:

   | Variable | Required | Notes |
   | --- | --- | --- |
   | `FLASK_ENV` | Yes | Set to `production`. |
   | `DATABASE_URL` | Yes | Your Supabase PostgreSQL connection string (keep secret). |
   | `SECRET_KEY` | Yes | Random secret, **at least 32 characters**. |
   | `JWT_SECRET_KEY` | Yes | Separate random secret, **at least 32 characters**. |
   | `GOOGLE_CLIENT_ID` | Optional | Google OAuth 2.0 **Web** client ID. Required only for `POST /api/auth/google`; otherwise that endpoint returns HTTP `503`. |

   In production mode, the app enforces that `DATABASE_URL`, `SECRET_KEY`, and `JWT_SECRET_KEY` are set and that both secret keys are at least 32 characters long. Production uses `/tmp/uploads` for temporary upload storage.

4. Point Flutter builds at the Render URL with `/api` appended:

   ```powershell
   flutter build apk --dart-define=FITVISION_API_URL=https://<your-render-service>.onrender.com/api --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
   ```

## Google Sign-In configuration

FitVision supports Google Sign-In by obtaining a Google ID token in Flutter and verifying it on the Flask backend (`POST /api/auth/google`).

1. In **Google Cloud Console**, configure the OAuth consent screen and create:
   - A **Web application** OAuth 2.0 Client ID.
   - An **Android** OAuth 2.0 Client ID using the app's package name (`com.fitvision.app.fitvision`) and the SHA-1 fingerprint of the signing keystore (debug keystore for local testing, release keystore for release builds).
2. Configure the **backend** (local `.env` or Render environment variables) with the Web Client ID:

   ```text
   GOOGLE_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
   ```

3. Pass the **same Web Client ID** to the **Flutter** app at run/build time:

   ```powershell
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
   ```

   If `GOOGLE_SERVER_CLIENT_ID` is omitted when running Flutter, tapping **Continue with Google** displays `Google Sign-In is not configured.` Do not commit OAuth secrets or keystore credentials.

## Development status

FitVision is under active development as a student lab project. The Flutter app uses the Flask API (deployed on Render with Supabase PostgreSQL) for account access, profile sync, exercise browsing, plan generation, workout logging, and progress tracking. Remaining work includes secure persistent authentication and a sign-out flow.

## Team

| Team member | GitHub profile |
| --- | --- |
| [Member 1 name] | [GitHub profile URL] |
| [Member 2 name] | [GitHub profile URL] |
