# Discipline OS — Android app

A Flutter (Dart) Android app for Discipline OS. It talks to the same Express API as the website, so it uses the same account and data: today's habits and pending tasks, a weekly habit grid, attendance with present/absent buttons, to-dos, courses and marks.

Numbers like attendance %, mark totals and grades come from the server, so the app and the website always agree.

## Run it

Needs the Flutter SDK (stable) and the Android SDK.

```bash
flutter pub get
flutter test

# Try it with made-up data and no server
flutter run --dart-define=DEMO=true

# Against your server
flutter run --dart-define=API_BASE=https://your-app.onrender.com
```

## Build an APK

```bash
flutter build apk --release --split-per-abi --dart-define=API_BASE=https://your-app.onrender.com
```

The phone build is `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`. Copy it to the phone and allow "install unknown apps" to install it.

## How it's put together

- `lib/api.dart`: fetch wrapper. It sends the JWT as a Bearer header, uses a long timeout because the free server sleeps, and logs out on a 401.
- `lib/store.dart`: one bootstrap load (`GET /api/data`), then each write goes to the API and patches local state. Habit checks and to-do toggles update the screen first and roll back if the server refuses.
- `lib/week.dart`: week keys match the server: the date of the week's Sunday.
- `lib/screens/`: Today, Habits, Attendance, Tasks, More (courses, marks, log out).
- `lib/demo.dart`: an in-app fake server used only with `--dart-define=DEMO=true`.

The login token is stored with `flutter_secure_storage` (Android Keystore), not in plain preferences.
