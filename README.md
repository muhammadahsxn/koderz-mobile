# Koderz mobile

The Flutter app of Koderz, a platform for learning HTML, CSS and JavaScript. It logs in with Supabase and uses an Express API. The API is in the `backend` folder, a copy of the one of the website, and uses the same database.

## What is in the app

Everything from the website, with the same design as the website on a phone:

- **Start page, log in, create an account, forgot and new password.** You stay logged in
- **Dashboard** with your next lessons, progress, stars, badges, level, streak and the last 7 days
- **Courses and lessons** with examples that run in the lesson
- **Quizzes** with an explanation for every answer, and your latest results
- **Certificates** that you can print or save as PDF
- **Beeline**, the coding game, and **code challenges** that check your code. Both also work without an account
- **Playground** for HTML, CSS and JavaScript, with a console, templates, saved projects and a download. Also works without an account
- **Profile** with your name and picture
- **Admin** (only for admins): numbers, users, and editing lessons, questions, challenges, game levels and templates

## Run it in Chrome

You need Flutter 3.50 or newer and Node.js 22 or newer.

1. **Only the first time:** open a terminal in the `backend` folder, install the packages and make the settings file:

   ```powershell
   npm install
   Copy-Item .env.example .env
   ```

   Fill in `backend/.env` with the values from Supabase (**Project Settings > API Keys**). They are the same as in the `.env` of the website.

2. In the `backend` folder, start the server and keep the window open:

   ```bash
   npm run dev
   ```

   Check it at <http://localhost:5000/api/health>.

3. In a second terminal, in the `koderz-mobile` folder:

   ```bash
   flutter pub get
   flutter run -d chrome --web-port 5500
   ```

**Don't run this backend and the website's server at the same time.** Both use port 5000. The app works with either one.

Port 5500 matters. The server only answers browser addresses that it knows, and `http://localhost:5500` is one of them. To use another port, add its address to `CLIENT_ORIGIN` in `backend/.env`.

## "Forgot password?"

The link in the email must come back to the app. Add these addresses once in Supabase, under **Authentication > URL Configuration > Redirect URLs**, and keep the ones that are there:

- `http://localhost:5500/**` for Chrome
- `koderz://reset-password` for Android

## Settings

The Flutter app needs no settings on your own computer. The app uses the server at `http://localhost:5000` and asks it for the public Supabase settings (`GET /api/config`), like the website does.

For another server, copy `config/example.json` to `config/local.json`, fill it in, and run:

```bash
flutter run -d chrome --web-port 5500 --dart-define-from-file=config/local.json
```

| Setting | What it is |
|---|---|
| `API_BASE_URL` | Address of the Koderz server |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | Optional. Leave both empty to get them from the server |

The Supabase **secret** key belongs only in `backend/.env`, never in `config/` or `lib/`: everything in an app can be read by the people who install it. Git ignores `backend/.env` and `config/local.json`.

## The backend is a copy

The original is in the website project (`koderz/backend`). **Change the backend there first**, then copy the change here, or the two will drift apart. From the `koderz-mobile` folder, with the website folder next to it:

```powershell
foreach ($name in 'config','middleware','routes','utils') { Copy-Item "../koderz/backend/$name/*" "backend/$name" -Recurse -Force }
Copy-Item "../koderz/database/*" "backend/database" -Recurse -Force
```

These files differ on purpose, so change them by hand: `app.js` and `server.js` (no web pages here), `package.json`, and the files in `tests/`. Also delete by hand what was deleted in the website. Then run `npm test` in `backend`.

For a new, empty Supabase project, run the files in `backend/database` in the order of their numbers in the SQL Editor. Your existing project already has its tables.

## Check the code

```bash
flutter analyze
flutter test
```

And in the `backend` folder: `npm test`.

The tests use a pretend login and a pretend server, so they need no internet and never touch real data.

## Android

The code is ready for Android, but it has not been tried there yet. It needs Android Studio (or the Android SDK). In the emulator the app uses `http://10.0.2.2:5000`, which is the emulator's address for your computer. A real phone needs the address of your computer in `API_BASE_URL`, such as `http://192.168.1.20:5000`. A release build needs a server with `https`.

## Folders

```
lib/
├── main.dart, app.dart   start of the app
├── navigation.dart       the tabs, and opening pages
├── config/               server address, colours and fonts
├── models/               data from the API, as Dart classes
├── services/             Supabase login, API calls, saving on the device
├── state/                who is logged in (Provider)
├── screens/              one folder for each part of the app
├── widgets/              parts that screens share; sandbox/ runs code safely
└── utils/                form rules, code colours, the game and challenge runners
test/                     automated tests
config/example.json       template for the app settings
backend/                  the API: Express server, database files and their tests
```

## Good to know

- Code in the playground, projects and half-finished programs are saved on the device, like the website saves them in the browser. The website and the app don't share them. Stars, lessons and quizzes are in your account, so they are the same in both
- The DM Sans and JetBrains Mono fonts are downloaded at the first start
