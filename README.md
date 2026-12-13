# UTS SmartRoom

UTS Room Booking is a Flutter Android application and React Web Admin for the CSS3344 campus-room reservation project. Both clients use Supabase Auth, Postgres/PostgREST and Storage under row-level security (RLS). The mobile client also stores user-scoped snapshots in SQLite for offline viewing.

**Current Web Admin deployment:** TODO(user): add the deployed Vercel or Netlify URL. No deployment is configured in this repository.

## Current mobile version

The Flutter app includes a shared editorial design, bundled fonts and room photos, room search and campus map, booking requests with admin approval, check-in/out, notifications, reports and profile editing. The room assistant supports local request parsing; optional cloud interpretation requires the separately configured Edge Function and explicit build flag described in [Assistant setup](docs/AI_ASSISTANT_SETUP.md).

| Home | Room search |
| --- | --- |
| ![Home](docs/screenshots/home.png) | ![Rooms](docs/screenshots/rooms.png) |

Screenshots use test fixtures. They do not contain production bookings or accounts.

The repository contains source, assets, tests and database migrations. APKs, local configuration, signing keys, cached data and temporary exports are excluded. See [Source release notes](docs/SOURCE_RELEASE.md) for validation, packaging and deployment boundaries.

## Architecture

```mermaid
flowchart LR
  Student[Flutter Android app\nStudent / Lecturer]
  Local[(SQLite cache\nuser-scoped snapshots)]
  Backend[Supabase\nAuth JWT · REST/PostgREST\nPostgres · Storage · Realtime]
  Admin[React Web Admin\nAdministrator]
  Student <--> Backend
  Admin <--> Backend
  Student <--> Local
```

The UI dispatches BLoC events. BLoCs depend on repository interfaces; Supabase repository implementations own API and Storage calls. Cached repository wrappers consult `CacheContext`, which coordinates reachability and SQLite snapshots. The Web Admin uses `@supabase/supabase-js`; database RLS and Storage policies enforce access for both clients.

## Flutter app setup

Requirements: Flutter/Dart compatible with `pubspec.yaml` (project verified with Flutter 3.50.1 / Dart 3.14.0), Android SDK, and Java 17 or newer supported by the installed Android Gradle Plugin.

```powershell
flutter pub get
Copy-Item env.example.json env.json
```

Edit `env.json` with the project's Supabase URL and **publishable/anon key**. `env.json` is ignored by Git. Never place a Supabase secret/service-role key in the app.

```powershell
flutter run --dart-define-from-file=env.json
```

To run tests: `flutter test`. To build a debug APK: `flutter build apk --debug --dart-define-from-file=env.json`. Release builds use `android/key.properties`, ignored by Git, and the external keystore at a private path outside this repository; back up that keystore and its credentials securely. Build with:

```powershell
flutter build apk --release --dart-define-from-file=env.json
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk` (build output is ignored by Git).

## Supabase setup

Create a Supabase project and use its SQL Editor. Run these scripts in order on a **fresh** project. Do not execute SQL from the app. The project in this repository is not automatically changed by these instructions.

1. `supabase/migrations/001_init.sql` — schema, constraints, RLS, triggers and Storage buckets.
2. `supabase/seed.sql` — buildings, rooms, facilities and booking rules.
3. `supabase/RUN_002.sql` — privacy-safe busy-slot RPC.
4. `supabase/RUN_005.sql` — add bookings and notifications to Supabase Realtime.
5. `supabase/RUN_006.sql` — available-room RPC.
6. `supabase/RUN_007.sql` — verified building names and coordinates.
7. `supabase/RUN_008.sql` — one-time owner image-path attachment for open room reports.
8. `supabase/migrations/005_notification_copy.sql` and `006_rooms_busy_today.sql` — current notification copy and daily room availability (skip the copy script if applying 007 below).
9. `supabase/migrations/007_booking_lifecycle.sql` — linked booking notifications, check-in time windows and check-in Realtime events. See [the lifecycle integration guide](docs/BOOKING_LIFECYCLE_INTEGRATION.md) for deployment checks and remaining live tests.
10. Apply `supabase/RUN_010.sql` for the timetable, then `supabase/migrations/20261210083142_verified_timetable_guard.sql` to limit this snapshot to its verified source week and enforce coverage for bookings. Dates outside the snapshot require a new verified timetable export.

`supabase/RUN_ME.sql` is a combined bootstrap alternative for steps 1–2 plus grants and verification; use it **instead of**, not in addition to, `001_init.sql` and `seed.sql`. `migrations/002_availability.sql` mirrors `RUN_002.sql`, `migrations/003_available_rooms.sql` mirrors `RUN_006.sql`, and `migrations/004_report_image_path.sql` mirrors `RUN_008.sql`; do not run both copies. `RUN_005.sql` and `RUN_007.sql` have no numbered migration copy. Read `docs/BACKEND.md` before applying any SQL. These scripts are one-time changes where noted; do not rerun non-idempotent scripts after success.

After schema setup, create an account through Supabase Auth. To make the first administrator, obtain the account UUID in **Authentication → Users**, then in the SQL Editor run the profile promotion statement shown in [docs/BACKEND.md](docs/BACKEND.md#how-to-run). No privileged key belongs in either client. Configure Supabase Auth redirect/site URLs for the Web Admin when required.

## Web Admin setup and deployment

The admin app lives in `web_admin/`. It requires Node.js 20.19+ or 22.12+.

```powershell
cd web_admin
npm install
Copy-Item .env.example .env
```

Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` in `web_admin/.env`, then run:

```powershell
npm run dev
npm run typecheck
npm run build
```

For Vercel or Netlify, set the project root to `web_admin`, build command to `npm run build`, and output directory to `dist`; configure the same two public environment variables in the hosting dashboard. Hosting configuration files provide the SPA fallback. See [web_admin/README.md](web_admin/README.md). **Deployment URL: TODO(user).**

## Feature and course-brief mapping

| Graded item | Implementation / evidence |
|---|---|
| 1. Secure authentication | Login/registration: `lib/features/authentication/screens/login_screen.dart`, `register_screen.dart`; state and admin/inactive account routing: `lib/features/authentication/bloc/auth_bloc.dart`; Supabase Auth/session/profile: `lib/data/repositories/supabase_auth_repository.dart`; startup/session setup: `lib/main.dart`. |
| 2. BLoC dashboard and API-backed state | `lib/features/dashboard/screens/dashboard_screen.dart`, `lib/features/dashboard/bloc/dashboard_bloc.dart`; booking and notification streams: `lib/data/repositories/supabase_booking_repository.dart`, `supabase_notification_repository.dart`. |
| 3. Location-aware mapping and nearest room | Map: `lib/features/location/campus_map_screen.dart`; permissions/location: `location_bloc.dart`, `location_service.dart`; distance ordering and availability: `lib/features/rooms/bloc/nearest_rooms_bloc.dart`, `lib/features/location/room_distance.dart`; room availability: `lib/features/rooms/bloc/room_availability_bloc.dart`, `lib/data/repositories/supabase_room_repository.dart`. The implemented locator ranks rooms; a separate nearest-facility locator is not present. |
| 4. Interactive submission, camera/gallery, validation and uploads | Room problem form/list: `lib/features/reports/screens/report_room_problem_screen.dart`; BLoC: `lib/features/reports/bloc/reports_bloc.dart`; picker/compression: `lib/data/repositories/report_image_source.dart`; report Storage/PostgREST: `lib/data/repositories/supabase_report_repository.dart`. Booking-document selection/upload: `lib/features/booking/screens/room_booking_screen.dart`, `lib/data/repositories/supabase_booking_repository.dart`. |
| 5. Local offline cache and online/offline handling | SQLite/cache and migrations: `lib/data/cache/app_cache.dart`; orchestration: `cache_context.dart`; cached repositories: `cached_repositories.dart`; reachability/banner: `lib/features/connectivity/connectivity_cubit.dart`, `lib/main.dart`; cache tests: `test/offline_cache_test.dart`, `test/report_cache_test.dart`. |
| 6. Asynchronous notifications | User-scoped Realtime notifications: `lib/data/repositories/supabase_notification_repository.dart`; state/list: `lib/features/notifications/bloc/notifications_bloc.dart`, `screens/notifications_screen.dart`; Android display and booking reminders: `lib/features/notifications/services/local_notification_coordinator.dart`. |
| REST API integration | Supabase repositories under `lib/data/repositories/`; schema and endpoint list in `docs/BACKEND.md`. Web client queries are in `web_admin/src/db.ts`. |
| Bug-free execution / QA evidence | Automated suite: `test/`; manual device, permissions, offline and role round-trip cases: `docs/TEST_CHECKLIST.md`. |
| Separate Web Admin | Routes and admin authorization: `web_admin/src/App.tsx`; pages: `Dashboard.tsx`, `Bookings.tsx`, `Rooms.tsx`, `Facilities.tsx`, `Reports.tsx`, `Users.tsx`; client setup: `web_admin/src/db.ts`. |
| Admin booking approval and reports | `web_admin/src/Bookings.tsx`, `web_admin/src/Reports.tsx`; RLS and booking-status notification trigger: `supabase/migrations/001_init.sql`. |
| No double booking | Database GiST exclusion constraint and maintenance conflict triggers in `supabase/migrations/001_init.sql`; application handles conflicts in `lib/data/repositories/supabase_booking_repository.dart`. |
| Installable Android APK | Android identity/signing: `android/app/build.gradle.kts`, `android/key.properties` (local only); release output: `build/app/outputs/flutter-apk/app-release.apk`. |
| GitHub repository / source control | This repository starts from the prepared current source snapshot. |
| Admin pages required by the brief | Present: login/role gate, dashboard, booking requests, rooms, facilities, users, room reports. Not included in this version: maintenance-block management, booking-rules editor, CSV analytics export, broadcast/targeted notification composer. |

## QA and further documentation

The room assistant is available from Home and Rooms. It supports local Chinese/English request parsing, live availability, editable conditions and prefilled booking confirmation. Cloud Gemini extraction is opt-in and requires a verified free project with no billing account; see [free AI assistant setup](docs/AI_ASSISTANT_SETUP.md). The default build uses basic mode and makes no model API calls.

See [docs/TEST_CHECKLIST.md](docs/TEST_CHECKLIST.md) for manual verification and [docs/REPORT_NOTES.md](docs/REPORT_NOTES.md) for the technical-report outline. Build, test and secret-scan status should be updated with each release.

Timetable refresh verified 10 Dec 2026: apply `supabase/migrations/20261210084616_refresh_verified_class_time.sql` after the coverage guard to incorporate the public MTM 3373/G01 time correction. See `docs/timetable_public/verification.json`.
