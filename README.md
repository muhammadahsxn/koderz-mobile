# Koderz Mobile

Koderz is a learning platform for HTML, CSS and JavaScript. This repository holds its mobile app, built with Flutter, together with the Express API it talks to. Students work through courses, take quizzes, earn certificates and practise in a coding game, code challenges and a live playground.

## Features

- **Accounts**: sign up, log in, password reset by email, and a session that stays signed in
- **Dashboard**: next lessons, course progress, stars, badges, level, streak and activity of the last 7 days
- **Courses and lessons**: HTML, CSS and JavaScript lessons with runnable examples
- **Quizzes**: an explanation for every answer and a history of recent results
- **Certificates**: generated as a PDF when a course is completed
- **Beeline**: a coding game where students program a bee through a garden
- **Code challenges**: tasks that check the student's code automatically
- **Playground**: an HTML, CSS and JavaScript editor with a console, templates, saved projects and download
- **Profile**: name and profile picture
- **Admin panel**: statistics, user management, and editing of lessons, questions, challenges, game levels and templates

Beeline, the challenges and the playground also work without an account.

## Tech stack

| Part | Technology |
|---|---|
| App | Flutter, Dart, Provider |
| Authentication | Supabase Auth (`supabase_flutter`) |
| API | Node.js 22, Express 5 |
| Database | Supabase (PostgreSQL) |
| Code execution | Sandboxed iframe (`allow-scripts` only), in a web view on Android |
| PDF | `pdf`, `printing` |

## Architecture

```
Flutter app ──login──▶ Supabase Auth
     │
     └──Bearer token──▶ Express API (backend/) ──▶ Supabase database
```

- The app signs in with Supabase Auth and sends the access token to the API as `Authorization: Bearer <token>`.
- The API checks the token, reads and writes the database, and decides about roles, scores and certificates.
- Student code never runs in the app itself, only inside a locked-down sandbox.

## Project structure

```
lib/
├── main.dart, app.dart   app entry point, routing after login and logout
├── navigation.dart       bottom tabs and page navigation
├── config/               server settings, theme, course colours
├── models/               API data classes
├── services/             Supabase auth, API client, one service per API area
├── state/                signed-in user and profile (ChangeNotifier)
├── screens/              one folder per feature
├── widgets/              shared UI; sandbox/ runs student code
└── utils/                validators, syntax highlighting, game and challenge runners, rewards
test/                     widget and unit tests with a fake server and login
config/example.json       template for app settings
backend/                  Express API, SQL migrations and seeds, API tests
android/, web/            platform projects
```

## Getting started

### Requirements

- Flutter 3.50 or newer
- Node.js 22 or newer
- A Supabase project

### 1. Database

In a new Supabase project, run the SQL files in `backend/database` in the SQL Editor, in the order of their numbers: first `migrations/`, then `seeds/`.

### 2. API

```bash
cd backend
npm install
```

Create a file `backend/.env` with these four settings and fill in your own values: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY` and `PORT`. Then start the server:

```bash
npm run dev
```

The API runs on `http://localhost:5000`. Check it at `http://localhost:5000/api/health`.

### 3. App

```bash
flutter pub get
flutter run -d chrome --web-port 5500
```

Use port 5500: the API only accepts browser requests from the addresses in `CLIENT_ORIGIN`, and `http://localhost:5500` is allowed by default.

### Configuration

With no settings, the app uses `http://localhost:5000` (`http://10.0.2.2:5000` in the Android emulator) and loads the public Supabase settings from `GET /api/config`.

To point the app at another server, copy `config/example.json` to `config/local.json` and run with it:

```bash
flutter run -d chrome --web-port 5500 --dart-define-from-file=config/local.json
```

| Setting | Description |
|---|---|
| `API_BASE_URL` | Address of the Koderz API |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | Optional. Leave empty to load them from the API |

The Supabase secret key belongs only in `backend/.env`. Never put it in `config/` or `lib/`. Both `backend/.env` and `config/local.json` are ignored by Git.

### Password reset links

For "Forgot password?" to return to the app, add these under **Authentication > URL Configuration > Redirect URLs** in Supabase:

- `http://localhost:5500/**` for the browser
- `koderz://reset-password` for Android

## Tests

```bash
flutter analyze
flutter test
```

```bash
cd backend
npm test
```

The Flutter tests use a fake login and a fake server, so they need no network and never touch real data.

## Building for Android

```bash
flutter build apk --release --dart-define-from-file=config/local.json
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. A release build needs an API served over `https`; plain `http` only works in debug builds. On a physical phone, set `API_BASE_URL` to an address the phone can reach.

The app is developed and tested in Chrome. Android support is in place but has not been tested on a device yet.

## License

The API in `backend/` is released under the MIT License. See [backend/LICENSE](backend/LICENSE).

## Credits

Built by [muhammadahsxn](https://github.com/muhammadahsxn) as part of a mobile app development course.
