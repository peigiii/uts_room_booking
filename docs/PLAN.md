# PLAN: UTS Room Booking — close the gaps for CSS3344 (Flutter app + Web Admin)

## 0. Context (read first)
- Existing project: Flutter Android app `uts_room_booking` (Student/Lecturer side mostly done: login/register, browse/search/filter rooms, details, availability, booking with document upload, My Bookings, cancel, history, QR code, check-in/out, notifications + unread counter, report room problems). Currently uses Firebase config + local storage with sample room data.
- Course brief (CSS3344, graded): Flutter Android app + **compulsory Web Admin backend**. Must have 6 essential features:
  1. Secure auth (token management, login/register API)
  2. MVVM/BLoC dashboard (reactive UI from API endpoints)
  3. Location-aware feature (GPS mapping, nearest facility locator)
  4. Interactive data submission (camera/gallery upload, form validation)
  5. Local offline caching (SQLite or local storage)
  6. Asynchronous notifications (push/local alerts or toast)
  Plus: REST API integration, offline/online handling, bug-free execution, separate Web Admin panel, GitHub repo, installable APK.
- **Hard constraint: everything must be free, no credit card.**

## 1. Decisions already made (do not change without asking)
- **Backend: Supabase free tier** (Postgres + Auth(JWT) + Storage + auto REST API via PostgREST + Realtime). Reason: free without card, gives a real REST API and token-based auth, and Firebase Storage needs a paid plan for new projects. Replace Firebase usage; remove unused Firebase packages at the end.
- **Maps: `flutter_map` + OpenStreetMap tiles + `geolocator`** (no paid API key).
- **Offline cache: `sqflite`** (or `drift` if the project already uses it) + `connectivity_plus`.
- **Notifications: `flutter_local_notifications`** driven by Supabase Realtime on the `notifications` table. FCM push is optional/stretch only.
- **Web Admin: React + Vite + TypeScript + `@supabase/supabase-js`**, UI with Tailwind (or plain CSS). Deploy free on Vercel/Netlify. Lives in `/web_admin` in the same repo.
- State management: keep whatever the app already uses if it is BLoC or Provider-MVVM; if it is something else, migrate the dashboard + bookings features to **BLoC** and tell me first.

## 2. Working rules for you (Codex)
- Work **one phase at a time**. After each phase: run `flutter analyze` (must be 0 errors/warnings), run tests, list changed files, then STOP and wait for my "next".
- Do not delete or rewrite existing working screens; refactor behind repository interfaces.
- Never commit secrets. Supabase **anon key** goes in a `.env`/`--dart-define`; **service_role key must never appear in app or web code or git**. Add `.env` to `.gitignore` and commit `.env.example`.
- Small, focused commits with clear messages.
- If something is ambiguous (e.g. campus coordinates), put a clearly marked `TODO(user)` and ask instead of inventing data.

## Phase 0 — Audit (read-only, no code changes)
Produce `docs/AUDIT.md` containing: folder structure, state management in use, how data is currently stored (local vs Firebase), list of models/entities and fields, list of screens, packages in `pubspec.yaml`, any debug/temporary code (e.g. debug approve button), and a gap list vs the 6 essential features. Do not proceed until I confirm.

## Phase 1 — Supabase schema, security, seed data
Create `supabase/migrations/001_init.sql` (I will run it in the Supabase SQL editor):
- Extensions: `btree_gist`.
- Tables: `profiles` (id = auth.users.id, full_name, student_staff_id, role enum student|lecturer|admin, phone, is_active, created_at), `buildings` (id, name, lat, lng), `rooms` (id, building_id, name, type, capacity, floor, description, image_url, is_active, lat, lng), `facilities` (id, name), `room_facilities` (room_id, facility_id), `bookings` (id, user_id, room_id, start_time, end_time, purpose, attendees, status enum pending|approved|rejected|cancelled|completed, admin_note, qr_token, created_at), `booking_documents` (id, booking_id, file_path, file_name, size), `check_ins` (booking_id, checked_in_at, checked_out_at), `room_blocks` (room_id, start_time, end_time, reason — maintenance), `room_reports` (id, room_id, user_id, description, image_path, status open|in_progress|resolved, created_at), `notifications` (id, user_id, title, body, is_read, type, created_at), `booking_rules` (key, value — e.g. max_hours_per_booking, max_days_ahead, max_active_bookings).
- **Double-booking prevention in the database**: exclusion constraint on `bookings` using `EXCLUDE USING gist (room_id WITH =, tstzrange(start_time, end_time) WITH &&) WHERE (status IN ('pending','approved'))`. Also reject bookings overlapping `room_blocks` (trigger).
- Triggers: auto-create `profiles` row on signup; insert a `notifications` row when booking status changes.
- Helper `is_admin()` (SECURITY DEFINER) and **Row Level Security** on every table: users read/write only their own bookings, documents, reports, notifications, profile; everyone authenticated can read rooms/facilities/buildings; only admins can write rooms/facilities/blocks/rules and update booking status/users.
- Storage buckets: `booking-documents` (private, owner + admin access, PDF/DOC/DOCX, size limit), `room-images` (public read, admin write), `report-images` (private).
- `supabase/seed.sql`: a few buildings and ~10 rooms with facilities; use placeholder coordinates marked `TODO(user)`.
- Document in `docs/BACKEND.md`: ERD (mermaid), endpoint list (PostgREST tables/RPC), RLS summary, how to create the first admin (manually set `profiles.role='admin'`).

## Phase 2 — Flutter ↔ Supabase integration (essential features 1, 2, 4)
- Add `supabase_flutter`, `flutter_dotenv` (or dart-define).
- Create `lib/data/` repositories behind interfaces: `AuthRepository`, `RoomRepository`, `BookingRepository`, `NotificationRepository`, `ReportRepository`, `ProfileRepository`. Supabase implementations; UI never calls Supabase directly.
- **Auth**: register/login/logout, session persistence + automatic token refresh, role check (admins blocked from the mobile app or redirected with a message), friendly error handling, form validation.
- **Dashboard (BLoC/MVVM)**: upcoming bookings, quick stats, unread count, driven by repository streams (Supabase Realtime) so UI updates without manual refresh. Loading / empty / error states.
- Rooms list/search/filter/details/availability read from Supabase; availability computed from `bookings` + `room_blocks`.
- Booking creation: client validation (capacity, rules from `booking_rules`, date/time) + handle the DB overlap error with a clear message. Document upload to Storage with type/size/count validation (keep existing UI).
- Report room problem: description + **camera/gallery** image upload to `report-images`, validation.
- Cancel booking, history, QR (qr_token), check-in/out writing to `check_ins`.
- Remove the temporary debug approval and sample local data.

## Phase 3 — Offline cache (essential feature 5)
- SQLite tables mirroring: rooms (+facilities), my bookings, notifications, profile.
- Pattern: read from SQLite first, refresh from network, write-through on success; `connectivity_plus` banner "You are offline — showing saved data".
- Offline behaviour: browsing rooms, My Bookings, booking details and QR remain viewable. Creating/cancelling bookings while offline shows a clear message (no silent failure). Optional stretch: queue room-problem reports and sync when online.
- Add tests for the cache layer.

## Phase 4 — Location-aware feature (essential feature 3)
- Permissions (AndroidManifest) + runtime permission flow with denied/permanently-denied handling.
- **Campus Map screen**: `flutter_map` with OSM tiles, building/room markers, user's current location marker.
- **Nearest available room**: sort/filter rooms by distance from GPS (Haversine), optionally only those free in a chosen time slot; show distance in the room card. "Show on map" button from room details; optional "Open in Maps app" for directions.
- Fallback to a default campus center when GPS is unavailable.

## Phase 5 — Asynchronous notifications (essential feature 6)
- `flutter_local_notifications` setup (Android 13+ permission).
- Subscribe to Realtime inserts on the user's `notifications` rows → show a local notification + update unread badge (booking approved/rejected/cancelled, reminder).
- Booking reminder: schedule a local notification before start time.
- Toast/snackbar feedback for key actions.
- Stretch (only if free & time allows): FCM push.

## Phase 6 — Web Admin (`/web_admin`)
React + Vite + TS. Admin-only (check `profiles.role='admin'` after login; otherwise sign out with message). Pages:
1. Login
2. Dashboard: totals (pending / approved today / rooms / users), bookings-per-day and room-utilisation charts
3. Booking requests: table + filters, approve/reject with note, view uploaded documents (signed URLs), view all bookings and history
4. Rooms: CRUD, image upload, building/location (lat/lng), active toggle
5. Facilities: CRUD and assign to rooms
6. Availability: block a room for maintenance (date/time range + reason), list/remove blocks
7. Users: list/search, change role, activate/deactivate
8. Room problem reports: list, change status (open/in_progress/resolved)
9. Booking rules: edit max hours, max days ahead, max active bookings
10. Reports/analytics: date-range summary + **CSV export**
11. Send notification to a user/all users (inserts into `notifications`)
- Validation, loading/empty/error states, responsive layout, README with setup + deploy steps.

## Phase 7 — QA, cleanup, deliverables
- `flutter analyze` clean; unit tests for repositories/BLoCs; manual test checklist in `docs/TEST_CHECKLIST.md` covering all 6 essential features, online/offline, permission denied cases, admin approve → student notification round trip.
- Remove unused Firebase config/packages; confirm no secrets in git history/files.
- `flutter build apk --release` instructions; output `build/app/outputs/flutter-apk/app-release.apk`.
- Root `README.md`: overview, architecture diagram (mermaid), setup for app + Supabase + web admin, env variables, admin account creation, deployed Web Admin URL, feature ↔ brief mapping table.
- Prepare `docs/REPORT_NOTES.md`: architecture, data flow (app ↔ REST ↔ DB), state-management explanation, tools used — raw material for the technical report.

## Acceptance checklist (all must be true)
- [ ] Register/login with JWT session persistence and refresh; role-based routing
- [ ] Dashboard updates reactively from backend
- [ ] GPS map + nearest-available-room works with permission handling
- [ ] Camera/gallery + document upload with validation
- [ ] SQLite offline cache; app usable offline for viewing
- [ ] Local notifications on booking status change
- [ ] Web Admin deployed with all pages above
- [ ] Double booking impossible (DB-level constraint)
- [ ] `flutter analyze` 0 issues; APK builds; no secrets committed
