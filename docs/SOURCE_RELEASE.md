# Source release — 13 December 2026

## Included

The new repository begins with the current prepared source snapshot. Previous repository history and obsolete Firebase configuration are not included; the original local branch history is preserved.

- Flutter mobile source and desktop/web platform scaffolding, shared icon and typography tokens, bundled fonts with licence files, app icons and room/campus images.
- Booking, offline cache, reports, profile, notifications, campus map and assistant flows with regression tests.
- Supabase migrations, seed/setup scripts, room-assistant and timetable-sync Edge Functions, SQL checks and sanitized public timetable fixtures.
- React Web Admin source, dependency lockfile, timetable status controls and configuration template.
- Setup instructions, asset provenance and two screenshots rendered using test fixtures.

## Configuration and deployment

Copy `env.example.json` to ignored `env.json` and provide your project's public Supabase URL and anon/publishable key. Copy `web_admin/.env.example` to `web_admin/.env` for the admin client. Never put service-role, model-provider or scheduler secrets into either client.

The default mobile build uses Basic mode for the assistant. Cloud interpretation is opt-in: follow `AI_ASSISTANT_SETUP.md` and build with `--dart-define=ROOM_AI_ENABLED=true` after configuring the backend. Basic mode remains available when cloud interpretation fails.

Deploying this source to a new Supabase project requires database setup and Edge Function configuration; a Git push alone does not deploy them. Read `BACKEND.md`, `BOOKING_LIFECYCLE_INTEGRATION.md`, `AI_ASSISTANT_SETUP.md` and `AUTOMATIC_TIMETABLE_SYNC.md`. Historical verification/deployment statements describe the original configured environment and do not certify a new project. The public timetable data is a dated reproducible fixture.

Release signing is configured through ignored `android/key.properties` and an external keystore. Configure your own signing credentials before building a release. Use `flutter build apk --release --dart-define-from-file=env.json`; use the debug build command in the README for development without release signing.

## Excluded

`env.json`, `.env` variants, signing credentials, private keystores, raw timetable exports, Supabase CLI state, build products, APKs, local databases, generated preview folders and agent scratch files are not included. Existing local APK exports remain under ignored `output/release/`.

## Validation

Source packaging checks on 13 December 2026: 210 Flutter tests passed, 27 offline JavaScript tests passed, static analysis found no issues, and the Web Admin production build succeeded.

Run `flutter analyze --no-pub` and `flutter test --no-pub`. Offline JavaScript checks: `node --experimental-strip-types --test test/timetable_public_test.mjs test/semester_projection_test.mjs supabase/functions/room-assistant/handler.test.mjs supabase/functions/timetable-sync/sync.test.mjs`. Admin validation: run `npm ci` then `npm run build` under `web_admin`.

Database integration checks require a separately configured test backend and are not run against production as part of source packaging. The release APK was signature-verified and its packaged font manifest checked; this does not replace physical-device or live-backend testing.

Asset provenance is recorded in `CAMPUS_PHOTOS.md` and `CAMPUS_PHOTOS.json`; campus photographs do not claim an open-source licence. Font licences are included under `assets/fonts/`.
