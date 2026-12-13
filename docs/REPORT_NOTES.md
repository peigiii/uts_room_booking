# Technical report notes — UTS Room Booking

> Draft raw material. Replace all `TODO(user)` placeholders with team-confirmed details, final screenshots, and measured results before submission.

## Project and team

- **Project:** UTS Room Booking, CSS3344 mobile app and Web Admin.
- **Institution / course:** Universiti Teknologi Sarawak (UTS) / CSS3344.
- **Team members, student IDs and roles:** TODO(user).
- **Supervisor / class / submission date:** TODO(user).
- **Repository URL:** https://github.com/agnes185/uts_room_booking. **Deployed Web Admin URL:** TODO(user).
- **Evidence screenshots and device details:** TODO(user).

The system supports room discovery, booking, booking documents, QR/check-in flows, problem reports, user notifications and an administrator web interface. Supabase provides the shared online data and access control. The Android client keeps selected user-scoped lists available for offline viewing.

## UI/UX decisions

- Mobile screens use Flutter Material components and a consistent green accent (`#238B60`) for the UTS room-booking actions.
- Common booking/report actions are surfaced from the dashboard; status chips, validation messages, loading/empty/error states and SnackBars provide immediate feedback.
- Report Room Problems retains a two-tab pattern: **New Report** and **My Reports**. Camera/gallery preview can be removed or replaced; status labels are presented as Open, In Progress and Resolved.
- The offline banner states when saved data is shown. Protected writes require internet and display a clear message.
- Web Admin uses React Router pages and responsive styling for the administrator workflow.
- **Final phone screenshots and user feedback:** TODO(user).

## Tools and versions

| Tool | Version / configuration |
|---|---|
| Flutter | 3.50.1 (project verification environment) |
| Dart | 3.14.0 |
| Android | `applicationId` and `namespace`: `my.edu.uts.roombooking`; `compileSdk` remains 37 |
| Android Gradle Plugin | 9.1.1 (`android/settings.gradle.kts`) |
| Kotlin Gradle plugin | 2.4.0 declared in `android/settings.gradle.kts`; Flutter's Android build currently reports resolved KGP 2.4.10 |
| Android Studio bundled Java | OpenJDK 25.0.4 in the build environment; Java 17+ toolchain configuration in the app |
| Node.js / npm | 22.14.0 / 10.9.2 in the documentation environment; Web Admin supports Node 20.19+ or 22.12+ |
| Supabase Flutter | `supabase_flutter` ^2.18.3 |
| State management | `flutter_bloc` ^9.1.1, `equatable` ^3.0.0 |
| Local cache / connectivity | `sqflite` ^2.4.6, `connectivity_plus` ^7.3.2 |
| Maps / location | `flutter_map` ^8.3.2, `geolocator` ^14.0.1, `latlong2` ^0.10.1 |
| Image input | `image_picker` ^1.2.4, `image` ^4.13.1 |
| Web Admin | React ^19.3.1, Vite ^8.3.6, TypeScript ~7.0.2, `@supabase/supabase-js` ^2.119.2 |
| Automated checks | `flutter test`; Flutter analyze; `npm run typecheck`, `npm run build` |

`shared_preferences` is no longer a direct app dependency or imported by app/tests; `supabase_flutter` currently brings it in transitively for its local session storage.

Versions above are those declared or observed in this project environment; **TODO(user):** add exact device/OS, Supabase project region/plan, and final build IDs.

## Architecture and state management

The Flutter UI does not call Supabase or image-picker APIs directly. Screens send events to BLoCs/Cubits. BLoCs depend on repository interfaces. Supabase implementations handle Auth, PostgREST, Realtime and Storage. Cached repository decorators use `CacheContext` and `AppCache` to apply online checks, SQLite reads and write-through snapshots. `AuthBloc` coordinates the current profile and protected route access.

```mermaid
flowchart LR
  Screens[Flutter screens] -->|events / state| Blocs[BLoCs and Cubits]
  Blocs --> Interfaces[Repository interfaces]
  Interfaces --> Repos[Supabase repository implementations]
  Interfaces --> Cached[Cached repository decorators]
  Cached --> Context[CacheContext + connectivity]
  Context --> SQLite[(AppCache / SQLite)]
  Repos <--> Supabase[Supabase Auth · PostgREST · Realtime · Storage]
  Web[React Web Admin] <--> Supabase
```

```mermaid
sequenceDiagram
  actor User
  participant UI as Flutter screen
  participant B as Feature BLoC
  participant R as Repository
  participant C as CacheContext / SQLite
  participant S as Supabase
  User->>UI: Request list or submit action
  UI->>B: Dispatch event
  B->>R: Call interface method
  alt Read with saved snapshot
    R->>C: Read user-scoped cached rows
    C-->>B: Cached models for immediate display
    R->>S: Refresh with authenticated JWT
    S-->>R: RLS-filtered rows
    R->>C: Replace snapshot after successful fetch
    R-->>B: Fresh models / update event
  else Protected write
    R->>C: Require online
    R->>S: PostgREST or Storage request
    S-->>R: Result enforced by RLS and constraints
    R->>C: Refresh related snapshot
    R-->>B: Success or clear failure
  end
```

## Data model and ERD summary

The authoritative schema is in `supabase/migrations/001_init.sql`; migration details and RLS behavior are in `docs/BACKEND.md`.

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : has
  BUILDINGS ||--o{ ROOMS : contains
  ROOMS ||--o{ ROOM_FACILITIES : offers
  FACILITIES ||--o{ ROOM_FACILITIES : assigned
  PROFILES ||--o{ BOOKINGS : requests
  ROOMS ||--o{ BOOKINGS : reserves
  BOOKINGS ||--o{ BOOKING_DOCUMENTS : attaches
  BOOKINGS ||--o| CHECK_INS : records
  ROOMS ||--o{ ROOM_BLOCKS : blocks
  ROOMS ||--o{ ROOM_REPORTS : reported
  PROFILES ||--o{ ROOM_REPORTS : submits
  PROFILES ||--o{ NOTIFICATIONS : receives
```

Main entities: `profiles` (Auth UUID, name, student/staff ID, role, phone, active flag); `buildings` and `rooms` (room identity/type/capacity/floor/description/image/active/coordinates); `facilities` and `room_facilities`; `bookings` (owner, room, interval, purpose, attendees, status, admin note, QR token); `booking_documents` (path/name/size); `check_ins` (check-in/out timestamps); `room_blocks` (maintenance interval/reason); `room_reports` (owner, room, description, optional image path, status); `notifications` (user, title/body/read/type); and `booking_rules` (key/value). IDs, constraints, indexes and foreign keys are detailed in the schema script.

## App data flow and offline synchronization

- Auth uses Supabase Auth JWT sessions. The client loads the signed-in user's `profiles` row before entering protected mobile screens.
- Room, booking, notification and report repository implementations query PostgREST with the active session. Report/booking image and document objects use Supabase Storage and private signed URLs.
- `CacheContext` scopes cache snapshots to the active user. It reads SQLite first for cached lists, attempts a network refresh when online, and replaces a snapshot after successful refresh. `connectivity_plus` and an authenticated reachability probe drive the offline/stale indicator.
- Booking create/cancel, report submission, upload and current availability operations require internet. They are not queued silently.
- Auth logout clears SQLite snapshots; a user identity change also clears old scoped snapshots.
- Realtime subscriptions refresh the user's booking/notification views. On Android, `LocalNotificationCoordinator` displays new notification rows and schedules booking reminders.
- **Conflict/recovery details:** database constraints are authoritative. Report image upload retries reuse the existing report UUID so they do not create another report.

## Security

- Supabase Auth issues and refreshes JWTs. The app and Web Admin use only the public publishable/anon key; no service-role key is needed in either client.
- RLS policies scope profiles, bookings, documents, reports and notifications to their owner, with administrator access determined from the active profile. Admin-only operations are also guarded by database triggers/constraints where specified.
- Booking overlap is prevented by a database GiST exclusion constraint; booking/maintenance conflicts use database triggers.
- `booking-documents` and `report-images` are private. Upload paths include the authenticated owner UUID. Reads are protected and served with signed URLs. `room-images` is public-read/admin-write.
- Report owners can update the description of their open report. After `RUN_008.sql` is applied, the database trigger also allows a correctly scoped image path to be attached once while the report is open; later path changes and edits to other columns remain rejected.
- `.env`, `env.json`, Web Admin local environment files and Android signing properties are ignored by Git. Release credentials and keystore remain outside source control.
- Secret-scan findings for this release: the only privileged-role wording found is in SQL grants and the project plan, not a credential. No Supabase secret key or database-password assignment/connection URI was found. An ignored Web Admin build asset contains a public-key type detector from the Supabase client dependency, not a configured credential. No exact `.env` or `env.json` file is tracked now or in Git history. The local `env.json` is ignored and contains client configuration; `android/key.properties` is ignored and the release JKS is outside the repository.

## Features by role

### Student

- Register, sign in/out and view profile; browse/search/filter rooms and inspect room details and availability.
- Create/cancel bookings, view booking history/details/QR, check in/out when eligible, attach supporting documents.
- Locate nearby available rooms, view booking notifications and reminders, submit room problem reports with optional camera/gallery photo.
- View cached rooms/bookings/notifications/profile/reports while offline; protected writes require internet.

### Lecturer

The mobile client exposes the same room, booking, location, notification and report workflows under the lecturer role; ownership/RLS still scopes records to that lecturer.

### Administrator

- Use the Web Admin to view dashboard metrics; approve/reject bookings with notes; manage rooms/facilities/users; and view/update room report status.
- Admin mobile access is blocked. Database RLS and admin role checks authorize administrative data.
- Maintenance block management, booking-rule editing, CSV export, and notification composition/broadcast are not included in this version.

## Limitations and future work

- A standalone nearest-facility search is not implemented; the mobile location feature ranks rooms and displays room/building points.
- The Web Admin omits maintenance blocks, booking rules, CSV export and notification composition.
- Notification pop-ups require the Android notification permission and Realtime connectivity; offline delivery of new server notifications is not promised.
- Private image signed URLs expire; report images are not copied into a durable local offline image cache.
- Network loss between report insertion and image upload is recoverable in the current BLoC session through Retry Upload. Persisting pending uploads across app restarts is future work.
- Room/building data, coordinates, descriptions and photos depend on the supplied seed/admin content. Verify any campus facts before publication.
- Automated tests do not replace device permission, live Supabase policy or administrator/student round-trip testing. `RUN_008.sql` must be applied by the project owner before image retry is expected to succeed.
- Future work: test restore/recovery of signing credentials, add the remaining Web Admin pages, implement nearest-facility search, persist upload retry state, and perform a full multi-device RLS/realtime QA pass.

## Phase 7 QA snapshot

- `flutter pub get`: completed after removing direct Firebase and unused dependencies.
- `flutter test`: all 47 tests passed.
- Debug APK: build completed with `flutter build apk --debug --dart-define-from-file=env.json`.
- Release APK: `build/app/outputs/flutter-apk/app-release.apk`, 62,848,798 bytes (59.9 MiB); built with the requested release command. `apksigner` verified the APK certificate matches the external release keystore.
- `flutter analyze`: no errors or warnings; 19 infos remain for the existing Material import deprecation.
- Supabase SQL scripts were not executed and no live Supabase project was accessed during this phase.
