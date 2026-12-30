# Source distribution

This distribution contains the Flutter application, React Web Admin, Supabase
migrations and functions, automated tests, configuration examples and bundled assets.
Font licence files and photograph provenance are included with their assets.

## Setup

Follow the root README for Flutter, Supabase and Web Admin setup. Configuration
templates contain public connection settings. Local environment files, signing
credentials and backend secrets must be supplied separately.

The room assistant runs in Basic mode by default. Optional cloud interpretation
is configured in [Assistant setup](AI_ASSISTANT_SETUP.md). Database and timetable deployment steps
are described in [Backend setup](BACKEND.md) and [Automatic timetable updates](AUTOMATIC_TIMETABLE_SYNC.md).

## Verification

Use the regression-check commands in the root README. Install the database test
dependency with npm ci --prefix tools/db-tests. For Web Admin, run npm ci and
npm run build in web_admin.

Release APK signing requires a private Android keystore. Source and asset changes
require a new build before installation. Local development caches, build output
and private configuration are excluded from the source distribution.
