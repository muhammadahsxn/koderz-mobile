# CLAUDE.md

Guidance for Claude when working in this project.
**Keep this file current:** whenever a change affects anything described here (features, structure, setup, conventions, status), update it in the same piece of work and add a line to the change log. Update `README.md` too when it is about setup, features or folders.

## What this is
The Flutter app of Koderz, made for the owner's mobile app development course. Login goes through Supabase Auth, everything else through the Express API with `Authorization: Bearer <token>`. The API is in `backend/`, a copy of the website's. The website project is `../koderz`; its `README.md` has the API table, its `CLAUDE.md` the rules. **Never change the website project from here.**

Write to the owner in simple English.

## Commands
- `flutter run -d chrome --web-port 5500` runs the app. First start the server in `backend/` with `npm run dev`
- `flutter analyze` and `flutter test`: run both after every change
- `dart format lib test`
- `npm test` in `backend/`, after a change there

Android Studio is not installed on purpose: the target is Chrome for now, but keep the code ready for Android (no `dart:html`, no web-only packages).

## Architecture

```
main -> StartupScreen -> KoderzApp -> openTab() / openPage()
screen -> AuthController / a service -> ApiClient -> Express API
                        \-> AuthService -> Supabase Auth
```

| Place | What belongs there |
|---|---|
| `lib/navigation.dart` | `AppTab`, `openTab()`, `openPage()`. A tab replaces everything, a page goes on top |
| `lib/app.dart` | Opens the right page after login, logout and a reset link. `_PhoneFrame` for wide windows |
| `lib/config/` | `app_config` (server), `theme` (`AppColors`, `AppRadius`, `codeStyle`), `tones` (colour and icon of a course) |
| `lib/models/` | API data as classes with `fromJson` |
| `lib/services/` | `AuthService` (the only file that uses Supabase), `ApiClient`, one service per part of the API, `PracticeService` (stars), `LocalStore` (on the device) |
| `lib/state/auth_controller.dart` | Who is logged in, the profile, the shared `api` and `practice` |
| `lib/screens/` | One folder per part of the app |
| `lib/widgets/` | Shared parts. `AppPage` (page with bottom bar), `PageLoader` (loading, error, content), `ToneCard`, `CodeEditor`, `SandboxView` |
| `lib/utils/` | `highlight` (code colours), `challenge_runner`, `game_runner`, `rewards` (badges, level, streak), `validators` |
| `test/helpers.dart` | `FakeAuthService`, and `openApp()` with a pretend server |

- State is a `ChangeNotifier` with the `provider` package. Keep it that way; no second state package.
- The session is saved and refreshed by `supabase_flutter`. Don't store tokens yourself.
- `ApiClient` turns every error into an `ApiException` with a message for the user. A 401 logs the user out, and the login screen shows why.
- When the profile can't be loaded, the app still opens with the name and email from the login, like the website.
- **Code of students only runs in `widgets/sandbox/`**: an iframe with `sandbox="allow-scripts"`, in Chrome directly and on Android inside a web view. Never run it anywhere else. `runInSandbox()` runs a page out of sight and returns its first message.

## Same as the website
The app looks and works like the website at phone width (800px and narrower). When the website changes, change the same thing here. These follow a file of `../koderz/frontend` closely:

| Here | Website |
|---|---|
| `config/theme.dart` | `css/base/tokens.css` |
| `utils/validators.dart` | `js/ui/auth-form.js` |
| `utils/challenge_runner.dart` | `js/features/challenge-runner.js` |
| `utils/game_runner.dart` (`_simulateGarden` is the same text) | `js/features/game-engine.js`, `game-runner.js` |
| `screens/play/garden.dart` | `js/pages/play/garden.js` |
| `screens/playground/playground_code.dart` | `js/pages/playground/` |
| `screens/admin/admin_kinds.dart` | `js/pages/admin/content-types.js` |
| `widgets/code_editor.dart` | `js/features/code-editor.js` |

Different on purpose: Run in Beeline scrolls the garden into view, code and projects are saved on the device and not shared with the website, "Full screen" in the playground opens a page of the app, the certificate is made as a PDF instead of printing the page, and password fields have a button that shows the password.

## Backend copy
- The owner wanted this project to be self-contained. **The source is `../koderz/backend`.** A backend change belongs there first (by the owner, or in that project), then it is copied here. Don't let the two drift apart. Copy it from this folder with:
  ```powershell
  foreach ($name in 'config','middleware','routes','utils') { Copy-Item "../koderz/backend/$name/*" "backend/$name" -Recurse -Force }
  Copy-Item "../koderz/database/*" "backend/database" -Recurse -Force
  ```
  Delete by hand what was deleted in the website, then run `npm test` in `backend/`. The README is for the public and leaves this out on purpose.
- `config/`, `middleware/`, `routes/`, `utils/` and `database/` are exact copies. Different on purpose: `app.js` and `server.js` (no web pages), `package.json`, the paths and the "not found" check in `tests/`. `tests/project.test.js` is not here, because it tests the web pages.
- It uses port 5000, like the website's server. Never run both at once.
- `backend/.env` holds the secret key. Never print, copy or commit it; the owner fills it in. It needs `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY` and `PORT`. **Never create a `.env.example`** or any other env template: the owner does not want one.

## Settings
- Without settings the app uses `http://localhost:5000` (`10.0.2.2` in the Android emulator) and reads the Supabase address and publishable key from `GET /api/config`.
- `--dart-define-from-file=config/local.json` overrides this. Git ignores everything in `config/` except `example.json`.
- The Supabase secret key belongs only in `backend/.env`, never in the Flutter code or a tracked file.

## How to add a screen
1. A model in `models/`, and a service in `services/` that takes the `ApiClient` (`context.read<AuthController>().api`).
2. A page returns an `AppPage` with a `PageLoader` in it, which shows loading, an error with "Try again", and the content.
3. Open it with `openPage()`. A new tab also needs a value in `AppTab` and a button in `AppPage`.
4. Add a test with `openApp(tester, auth, server: ...)`.

## Conventions
- Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`: since Flutter 3.50 Material is a separate package.
- Colours only from `AppColors`. One per course: HTML pink, CSS lavender, JavaScript peach, anything else mint.
- Show only real data, no invented numbers.
- Every file starts with a comment in plain words that says what it is for. Other comments explain why, not what.
- The server decides about roles, scores and certificates. `isAdmin` only decides what is shown.

## Gotchas
- **Port 5500 in Chrome:** the server only allows the browser addresses `localhost:5500` and its own. Another port gives "Cannot reach the Koderz server", although the server runs.
- After a package was added, stop `flutter run` and start it again. Hot restart does not load new plugins.
- The fonts are downloaded by `google_fonts` at the first start. The tests use `buildTheme(downloadFonts: false)`; the letters of the test font are wider than the real ones.
- A `TextStyle` with its own `fontWeight` also needs `fontFamily: fontOf(...)` (`config/theme.dart`). Google Fonts has one family per weight; without it the bold letters are fake.
- In Chrome, Flutter doesn't scroll by dragging with the mouse. Use `SidewaysScroll` for content that is wider than the screen.
- **Never compare browser windows with `==`** (such as `event.source` and an iframe's `contentWindow`). In the debug build of `flutter run` that reads a property of the locked page, the browser refuses, and the message is lost. Use `strictEquals` (`widgets/sandbox/sandbox_web.dart`). Check the sandbox with `flutter run` too: `flutter build web` hides this.
- A page in an iframe catches clicks above it. Dialogs are wrapped in `PointerInterceptor` for this.
- Beeline never stops drawing, so `pumpAndSettle()` hangs there. Use `pump(duration)`.
- On a wide window `_PhoneFrame` in `app.dart` shows the app as a phone-sized window on the mint page.
- `http` without https only works in Android debug builds (`android/app/src/debug/AndroidManifest.xml`).
- The link of "Forgot password?" needs the Redirect URLs in Supabase that the README lists.
- Never test by changing the owner's real data, and don't create accounts in the real Supabase project.

## Current status
- Done: every feature of the website, compared with it screen by screen at 412px in Chrome, with a pretend login and database.
- Not there yet: an own launcher icon.
- Not tried yet: Android, and anything with a real account (login, signup, reset email, uploading a picture to Supabase).

## Change log
- **2026-12-21**: The server's error for a missing setting no longer mentions `.env.example`. It now lists the settings that `backend/.env` needs (`backend/config/supabase.js`).
- **2026-12-21**: Removed `backend/.env.example` and every mention of it, on the owner's wish. The README and this file now list the four settings `backend/.env` needs.
- **2026-12-21**: Rewrote `README.md` as a public project README (features, stack, architecture, setup, tests, APK build, license). The backend copy steps moved here.
- **2026-12-21**: Fixed Beeline, the challenges, the playground and the lesson examples in `flutter run`: messages of the locked page were lost, so the bee never flew. Run in Beeline now scrolls the garden into view on a phone.
- **2026-12-20**: Built everything else from the website with the same design: start page, dashboard, courses, lessons, quizzes, certificates, Beeline, challenges, playground, profile editing, password reset and admin.
- **2026-12-20**: Copied the backend, its database files and its API tests from the website into `backend/`, so that the project is self-contained.
- **2026-12-20**: Created the project with theme, bottom navigation, login, signup, logout, saved session, the profile from the API, and tests.
