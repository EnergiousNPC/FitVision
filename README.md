# FitVision

FitVision is a university Software Engineering Lab project for personalized fitness workout planning and tracking. It combines a Flutter mobile application with a Flask REST API hosted on Render and a Supabase PostgreSQL database in production.

> **Development status:** FitVision includes authentication, fitness profile management, exercise browsing, personalized workout planning, custom workout creation, workout tracking, and progress monitoring. The mobile application communicates with the Flask backend.

## Technology and Tools

| Area | Technology |
|---|---|
| Mobile frontend | Flutter (Dart) |
| Backend | Python, Flask REST API |
| Production database | Supabase PostgreSQL |
| Local development database | MySQL or PostgreSQL |
| Automated test database | In-memory SQLite |
| ORM and migrations | SQLAlchemy, Flask-Migrate |
| Production backend hosting | Render |
| Authentication | JWT and Google Sign-In |
| Version control | Git and GitHub |

## Current Functionality

### Backend

- User registration and login with JWT authentication.
- Google Sign-In with backend token verification.
- Fitness profiles with goals, experience levels, training days, session duration, and available equipment.
- Exercise catalogue with muscle, difficulty, and equipment information.
- Custom exercises belonging to individual users.
- Custom workout plans with multiple days and configurable exercises, sets, reps, and rest periods.
- Rules-based workout plan generation using user profile information and available equipment.
- Saving and retrieving workout plans.
- Recording completed workouts and retrieving workout history.
- Body-weight log storage and retrieval.
- Database migrations and automated backend tests.

### Mobile Application

- Account registration and login using email/password or Google Sign-In.
- Fitness profile setup and synchronization with the backend.
- Exercise library with muscle, difficulty, and equipment filters.
- Exercise search with case-insensitive partial matching and typo tolerance.
- Exercise detail pages with exercise information and video previews.
- Private **My Exercises** section for creating and managing personal exercises.
- Custom workout plan creation with a title, multiple workout days, and configurable exercises.
- Workout plan generation based on the user's fitness profile and available equipment.
- Weekly workout schedule organized from Monday to Sunday.
- Workout sessions with per-set tracking, workout duration, and optional notes.
- Workout history with detailed completed-workout information.
- Progress dashboard with workout statistics, training volume, and per-exercise lifting-weight progression.
- Body-weight logging and tracking.

### Planned or Incomplete

- Persistent sign-in/session restoration.
- A complete sign-out flow.

**Project scope:** FitVision uses rule-based workout planning. It does not currently implement machine learning, computer vision, AI-based body analysis, or medical diagnosis.

## Repository Structure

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
│   ├── tests/
│   ├── .env.example
│   ├── requirements.txt
│   └── run.py
├── mobile/
│   ├── android/
│   ├── ios/
│   ├── lib/
│   │   ├── models/
│   │   ├── screens/
│   │   ├── services/
│   │   ├── data/
│   │   ├── utils/
│   │   └── main.dart
│   ├── assets/
│   ├── test/
│   ├── web/
│   ├── windows/
│   └── pubspec.yaml
├── .gitignore
└── README.md
```

## Local Development Setup

### Backend (Windows PowerShell)

1. Install Python and a local database such as MySQL or PostgreSQL.

2. From the repository root, create and activate a virtual environment:

   ```powershell
   cd backend
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

3. Create a local environment file:

   ```powershell
   Copy-Item .env.example .env
   ```

4. Edit `.env` with your local configuration:

   ```env
   FLASK_ENV=development
   SECRET_KEY=<local-random-string>
   JWT_SECRET_KEY=<local-random-string>
   DATABASE_URL=<local-database-url>
   GOOGLE_CLIENT_ID=<your-web-client-id>
   ```

   Example database URLs:

   - MySQL: `mysql+pymysql://<user>:<password>@localhost/fitvision_db`
   - PostgreSQL: `postgresql://<user>:<password>@localhost:5432/fitvision_db`
   - SQLite: `sqlite:///fitvision_dev.db`

   Google Client ID is optional when testing email/password authentication only.

5. Apply database migrations and seed the exercise catalogue:

   ```powershell
   python -m flask --app run db upgrade
   python -m seed.seed_exercises
   ```

   The seed script is idempotent and can be run multiple times.

6. Start the backend:

   ```powershell
   python run.py
   ```

### Backend Tests

The automated backend tests use an in-memory SQLite database, so a separate MySQL or PostgreSQL database is not required to run them.

```powershell
python -m pytest
```

### Mobile Application (Flutter)

Install the Flutter SDK, then run:

```powershell
cd mobile
flutter pub get
flutter run
```

By default, the application uses `http://10.0.2.2:5000/api` for an Android emulator connecting to a local Flask backend.

You can override the API URL using `FITVISION_API_URL`:

```powershell
# Physical Android device on the same local network
flutter run --dart-define=FITVISION_API_URL=http://<your-lan-ip>:5000/api

# Desktop or web with a local backend
flutter run --dart-define=FITVISION_API_URL=http://localhost:5000/api

# Production backend hosted on Render
flutter run --dart-define=FITVISION_API_URL=https://<your-render-service>.onrender.com/api
```

To analyze and test the Flutter application:

```powershell
flutter analyze
flutter test
```

## Production Deployment

FitVision uses **Supabase PostgreSQL** for its production database and **Render** to host the Flask backend.

Never commit passwords, secret keys, database connection strings, or other private environment values to Git.

### 1. Supabase PostgreSQL

1. Create a Supabase project.
2. Open the database connection settings and obtain the PostgreSQL connection string.
3. Configure the connection string with SSL enabled if required:

   ```text
   postgresql://<db-user>:<db-password>@<supabase-host>:<port>/<db-name>?sslmode=require
   ```

4. Apply database migrations and seed the exercise catalogue from a trusted environment with the production environment variables configured:

   ```powershell
   cd backend
   python -m flask --app run db upgrade
   python -m seed.seed_exercises
   ```

### 2. Render Backend Hosting

1. Create a Web Service on Render and connect the GitHub repository.
2. Configure the service:

   | Setting | Value |
   |---|---|
   | Root Directory | `backend` |
   | Build Command | `pip install -r requirements.txt` |
   | Start Command | `gunicorn run:app` |
   | Health Check Path | `/api/health` |

3. Configure the following environment variables in Render:

   | Variable | Required | Description |
   |---|---|---|
   | `FLASK_ENV` | Yes | Set to `production`. |
   | `DATABASE_URL` | Yes | Supabase PostgreSQL connection string. |
   | `SECRET_KEY` | Yes | Random secret, at least 32 characters. |
   | `JWT_SECRET_KEY` | Yes | Separate random secret, at least 32 characters. |
   | `GOOGLE_CLIENT_ID` | Optional | Google OAuth Web Client ID. Required for Google Sign-In. |

4. Build the Flutter APK using the deployed backend URL:

   ```powershell
   flutter build apk --dart-define=FITVISION_API_URL=https://<your-render-service>.onrender.com/api --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
   ```

## Google Sign-In Configuration

FitVision supports Google Sign-In by obtaining a Google ID token in Flutter and verifying it through the Flask backend.

1. In Google Cloud Console, configure the OAuth consent screen and create:
   - A Web application OAuth 2.0 Client ID.
   - An Android OAuth 2.0 Client ID using the application's package name (`com.fitvision.app.fitvision`) and the SHA-1 fingerprint of the signing keystore.

2. Configure the backend environment variable:

   ```text
   GOOGLE_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
   ```

3. Pass the same Web Client ID to Flutter when running or building the application:

   ```powershell
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.apps.googleusercontent.com
   ```

   If the client ID is not configured, Google Sign-In will not work.

Do not commit OAuth credentials or signing keystore information to the repository.

## Development Status

FitVision is a university Software Engineering Lab project under active development. It uses a Flutter mobile application connected to a Flask REST API, with Supabase PostgreSQL as the production database and Render for backend hosting.

The project focuses on personalized, rule-based workout planning, exercise management, workout tracking, and fitness progress monitoring.

Some authentication improvements, including persistent sign-in/session restoration and a complete sign-out flow, remain incomplete.

## Team

| Team Member | GitHub Profile |
|---|---|
| Md. Mehedi Hasan | https://github.com/EnergiousNPC |
| Ayshee Islam Liza | https://github.com/aysheeliza |
