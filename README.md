# UTS SmartRoom

UTS SmartRoom is a campus room-booking project for CSS3344. Students and lecturers use the Flutter Android app to find rooms and submit booking requests. Administrators review requests and manage rooms through the React web app. Both clients connect to Supabase.

Web Admin: https://peigiii.github.io/uts_room_booking/

Downloads: [Android APK](https://github.com/peigiii/uts_room_booking/releases/download/v1.0.1/UTS-SmartRoom-1.0.1.apk), [User Manual](https://github.com/peigiii/uts_room_booking/releases/download/v1.0.1/UTS_SmartRoom_User_Manual.pdf) and [HD screenshots](https://github.com/peigiii/uts_room_booking/releases/download/v1.0.1/HD_Screenshots.zip).

## Features

- Search by date, time, capacity and facilities, or find rooms near your location.
- Submit a booking with supporting documents and track its approval status.
- Check in and out of approved bookings, receive status notifications and booking reminders.
- Report room problems with a photo and follow their status.
- View previously loaded data offline. Creating or changing records requires an internet connection.
- Use the room assistant to enter booking conditions in Chinese or English. Local parsing is enabled by default; optional Gemini setup is described in [Assistant setup](docs/AI_ASSISTANT_SETUP.md).

The Web Admin includes bookings, rooms, facilities, users, room reports, timetable status and dashboard CSV export. It does not include editors for maintenance blocks or booking rules, or a broadcast-notification composer.

For course assessment, the teacher test-account login details are provided in Appendix A, item III, of the submitted report.

## Project structure

| Directory | Contents |
| --- | --- |
| `lib/` | Flutter screens, BLoCs, repositories and SQLite cache |
| `web_admin/` | React, TypeScript and Vite admin app |
| `supabase/` | SQL migrations, seed data, Edge Functions and database tests |
| `test/` | Flutter and JavaScript regression tests |
| `docs/` | Setup guides, data sources and manual test checklist |

The mobile app uses BLoC for state management. Repository implementations handle Supabase requests, while cached wrappers store account-specific snapshots in SQLite. Supabase Auth, database RLS and Storage policies control access for both clients.

```mermaid
flowchart LR
  Mobile[Flutter Android app]
  Cache[(SQLite cache)]
  Backend[Supabase Auth, Postgres, Storage and Realtime]
  Admin[React Web Admin]
  Mobile <--> Backend
  Admin <--> Backend
  Mobile <--> Cache
```

## Run the Android app

The project was tested with Flutter 3.50.1 and Dart 3.14.0. Install the Android SDK and a Java version supported by the Android Gradle Plugin, then run:

```powershell
flutter pub get
Copy-Item env.example.json env.json
```

Set the Supabase URL and publishable/anon key in `env.json`. This file is ignored by Git. Keep secret/service-role keys on the backend.

```powershell
flutter run --dart-define-from-file=env.json
```

For a release APK, configure `android/key.properties` with your private keystore, then build:

```powershell
flutter build apk --release --dart-define-from-file=env.json
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Signing files and build output are excluded from the repository.

## Set up Supabase

For a fresh project, apply the following scripts in the Supabase SQL Editor in order. Read [Backend setup](docs/BACKEND.md) before changing an existing database.

1. `supabase/migrations/001_init.sql`, then `supabase/seed.sql`.
2. `supabase/RUN_002.sql`, `RUN_005.sql`, `RUN_006.sql`, `RUN_007.sql` and `RUN_008.sql`.
3. `supabase/migrations/006_rooms_busy_today.sql`.
4. `supabase/migrations/007_booking_lifecycle.sql` and `007_admin_design_fields.sql`.
5. `supabase/RUN_010.sql`.
6. `supabase/migrations/20261210083142_verified_timetable_guard.sql` and `20261210084616_refresh_verified_class_time.sql`.
7. `supabase/migrations/20261213050800_semester_weekly_projection.sql`.

The later automatic-sync migrations also require the timetable Edge Function and scheduler configuration. See [Automatic timetable updates](docs/AUTOMATIC_TIMETABLE_SYNC.md). Copying this repository does not deploy those services to a new project.

Several scripts have equivalent copies. Run one copy only:

| SQL Editor script | Equivalent migration |
| --- | --- |
| `RUN_ME.sql` | `001_init.sql` plus `seed.sql`, grants and verification |
| `RUN_002.sql` | `002_availability.sql` |
| `RUN_006.sql` | `003_available_rooms.sql` |
| `RUN_008.sql` | `004_report_image_path.sql` |
| `RUN_009.sql` | `005_notification_copy.sql` |
| `RUN_010.sql` | `006_timetable.sql` |

`007_booking_lifecycle.sql` replaces the notification function from `RUN_009.sql` / `005_notification_copy.sql`, so the older copy is unnecessary for the sequence above. Do not apply it after the lifecycle migration.

Create an account through Supabase Auth, then promote the first administrator using the SQL in [Backend setup](docs/BACKEND.md#how-to-run). Configure Auth redirect URLs for your hosted admin site.

## Run the Web Admin

Use Node.js 20.19+ or 22.12+ for the web app.

```powershell
cd web_admin
npm ci
Copy-Item .env.example .env
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` in `.env`, then run `npm run dev`.

For hosting, use `web_admin` as the project root, `npm run build` as the build command and `dist` as the output directory. Add the same environment variables in the hosting dashboard. Routing files for Vercel and Netlify are included. The hosted site is https://peigiii.github.io/uts_room_booking/. See [Web Admin setup](web_admin/README.md) for details.

## Tests

From the project root:

```powershell
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

The JavaScript suite needs a Node.js version that supports `--experimental-strip-types` and the local PostgreSQL test dependency:

```powershell
npm ci --prefix tools/db-tests
node --experimental-strip-types --test test/booking_lifecycle_db_test.mjs test/report_category_db_test.mjs test/timetable_guard_db_test.mjs test/timetable_public_test.mjs test/semester_projection_test.mjs supabase/functions/room-assistant/handler.test.mjs supabase/functions/timetable-sync/sync.test.mjs
```

From `web_admin`, run `npm run typecheck` and `npm run build`. The database tests use PGlite locally; device and live-backend checks are listed in the [manual QA checklist](docs/TEST_CHECKLIST.md).

## More documentation

- [Booking flow](docs/BOOKING_FLOW_REQUIREMENTS.md)
- [Booking notifications and check-in integration](docs/BOOKING_LIFECYCLE_INTEGRATION.md)
- [Timetable sample data](docs/timetable_public/README.md)
- [UI styles and shared components](docs/DESIGN_SYSTEM.md)
- [Photo sources](docs/CAMPUS_PHOTOS.md)
- [Source packaging and configuration](docs/SOURCE_RELEASE.md)

Editable architecture and database views are in [docs/diagrams](docs/diagrams/Notation_and_Scope.md). The ERDs use Crow’s Foot notation and are checked against the SQL migrations.
