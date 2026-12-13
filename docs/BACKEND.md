# Supabase backend — Phase 1

This is a clean start for the existing Supabase Free project in Singapore. No local SharedPreferences records are migrated. This phase creates the database, security policies, Storage buckets and six-room catalogue only. It does not connect Flutter, configure Realtime subscriptions, or build the Web Admin.

## How to run

1. Open the project's **SQL Editor** in the Supabase Dashboard.
2. Paste the entire `supabase/migrations/001_init.sql` file and run it in one operation. It is a one-time migration for a fresh application schema; both files use transactions. If execution fails before commit, roll back the transaction before retrying. Do not re-run the migration after success.
3. Paste and run all of `supabase/seed.sql`. The seed can be repeated without duplicating rows and does not overwrite later admin edits.
4. Create an account using Supabase Auth signup, or **Authentication → Users → Add user**. Email confirmation is already off for development. No application login is connected yet. Signup creates a profile automatically; signup metadata may choose `student` or `lecturer`, never `admin`.
5. Copy the intended user's UUID from Authentication → Users. In the SQL Editor run the following, replacing the placeholder with that UUID. This is privileged manual administration, without an API key or password:

```sql
update public.profiles
set role = 'admin', is_active = true
where id = 'REPLACE_WITH_AUTH_USER_UUID'::uuid
returning id, full_name, role, is_active;
```

Confirm exactly one row is returned. If none is returned, verify that the account was created after the migration and that the UUID is correct. The role is read from the database on each request; no JWT role claim is trusted for admin rights. Subsequent admins can manage roles through authenticated profile updates. Avoid deactivating/demoting the only administrator. Do not put account credentials or project keys into these files.

## Schema and ERD

IDs are UUIDs except `rooms.id` (the original `R001`–`R006`) and `booking_rules.key`. Join tables and `room_blocks` have composite primary keys; `check_ins.booking_id` is its primary key. Coordinates are nullable latitude/longitude pairs, with geographic bounds. All dates use `timestamptz`; send ISO 8601 timestamps with explicit offsets (Malaysia is UTC+08:00). Floors, descriptions, images and coordinates are intentionally unfilled where the source has no values.

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : creates
  BUILDINGS ||--o{ ROOMS : contains
  ROOMS ||--o{ ROOM_FACILITIES : offers
  FACILITIES ||--o{ ROOM_FACILITIES : assigned
  PROFILES ||--o{ BOOKINGS : requests
  ROOMS ||--o{ BOOKINGS : reserved
  BOOKINGS ||--o{ BOOKING_DOCUMENTS : attaches
  BOOKINGS ||--o| CHECK_INS : records
  ROOMS ||--o{ ROOM_BLOCKS : maintenance
  ROOMS ||--o{ ROOM_REPORTS : concerns
  PROFILES ||--o{ ROOM_REPORTS : submits
  PROFILES ||--o{ NOTIFICATIONS : receives
  PROFILES {
    uuid id PK,FK
    text full_name
    text student_staff_id
    profile_role role
    text phone
    boolean is_active
    timestamptz created_at
  }
  BUILDINGS {
    uuid id PK
    text name
    float lat
    float lng
  }
  ROOMS {
    text id PK
    uuid building_id FK
    text name
    text type
    int capacity
    text floor
    text description
    text image_url
    boolean is_active
    float lat
    float lng
  }
  FACILITIES {
    uuid id PK
    text name
  }
  ROOM_FACILITIES {
    text room_id PK,FK
    uuid facility_id PK,FK
  }
  BOOKINGS {
    uuid id PK
    uuid user_id FK
    text room_id FK
    timestamptz start_time
    timestamptz end_time
    text purpose
    int attendees
    booking_status status
    text admin_note
    uuid qr_token UK
    timestamptz created_at
  }
  BOOKING_DOCUMENTS {
    uuid id PK
    uuid booking_id FK
    text file_path UK
    text file_name
    bigint size
  }
  CHECK_INS {
    uuid booking_id PK,FK
    timestamptz checked_in_at
    timestamptz checked_out_at
  }
  ROOM_BLOCKS {
    text room_id PK,FK
    timestamptz start_time PK
    timestamptz end_time PK
    text reason
  }
  ROOM_REPORTS {
    uuid id PK
    text room_id FK
    uuid user_id FK
    text description
    text image_path
    report_status status
    timestamptz created_at
  }
  NOTIFICATIONS {
    uuid id PK
    uuid user_id FK
    text title
    text body
    boolean is_read
    text type
    timestamptz created_at
  }
  BOOKING_RULES {
    text key PK
    jsonb value
  }
```

Enums: `profile_role = student | lecturer | admin`, `booking_status = pending | approved | rejected | cancelled | completed`, `report_status = open | in_progress | resolved`.

## Booking integrity

- `btree_gist` supports a GiST exclusion constraint on room plus `[start_time,end_time)` for pending/approved bookings. Adjacent bookings are valid; overlapping active bookings fail with SQLSTATE `23P01`, including concurrent writes. Completed, cancelled and rejected bookings do not reserve a slot.
- A trigger rejects booking/maintenance overlap. A symmetric block trigger rejects adding/moving a maintenance block over a pending/approved booking. Resolve those bookings explicitly first. Both paths lock the parent room, including old/new rooms when moved, to serialize concurrent booking/block creation under Supabase's default READ COMMITTED transaction isolation.
- Booking creation/reactivation and schedule/attendee changes enforce future start time, room and user activation, capacity and the seeded rules: maximum 3 hours per booking, start within 30 days, at most 3 active bookings per user. Active means pending/approved with `end_time` in the future. Owner row locks serialize the active-booking count. Cancelling/completing a booking releases it from the count; expiry alone does not change status or generate a notification.
- A user can only create their own pending booking. Their only booking update is cancellation from pending/approved while the original start is in the future; every other field must stay unchanged. All other updates require an admin. Booking ID, QR token and creation time are immutable. Bookings are retained as history rather than deleted through the API.
- A status change inserts one notification for the booking owner in the same transaction. No notification is inserted for a no-op status update. Admin notes are stored on the booking; notification type is `booking_status`.
- Availability is derived, not stored: an active room is free for a requested interval if it has no overlapping pending/approved booking or maintenance block. Ordinary users cannot read other people's bookings, so do not calculate global availability by fetching only the user's RLS-filtered bookings. Database conflicts are authoritative. A privacy-safe availability RPC/read model can be designed in Phase 2; none is exposed in this phase.

**Phase 2b addition:** After applying `supabase/migrations/002_availability.sql` (or the identical `supabase/RUN_002.sql` in the SQL Editor), authenticated active users can call `get_room_busy_slots(p_room_id text, p_from timestamptz, p_to timestamptz)`. The function returns only `start_time` and `end_time` for overlapping pending/approved bookings and maintenance blocks of an active room. It exposes no booking owner or block reason. The text room ID matches the Phase 1 schema (`R001`–`R006`). The Flutter client marks an hourly slot busy if any returned interval overlaps it; the database remains authoritative when a booking is submitted.

## RLS and privilege summary

RLS is enabled on all 12 application tables. Anonymous clients have no application-table grants. Active authenticated accounts can read buildings, rooms, facilities, room/facility assignments, room blocks and rules; only active admins may write them. `public.is_admin()` and `public.is_active_user()` are fixed-search-path SECURITY DEFINER functions that read profiles without recursive RLS. All trigger functions are in the non-API `app_private` schema with client execution revoked. Only the document upload policy helper is executable there by authenticated accounts.

- **Profiles:** owners can read their profile (including when deactivated), and active owners can update full name, student/staff ID and phone. A trigger prevents self-promotion, self-reactivation, identity changes and creation-time changes. Admins read/update all profiles. Signup alone inserts profiles; client deletes are unavailable.
- **Bookings:** active owners read/insert/cancel their own records; admins read/insert/update all. Triggers enforce the field/state restrictions above, regardless of UI behavior. No client deletes.
- **Booking documents:** owners and admins read, insert and delete metadata for the corresponding booking. No metadata updates: replace by deletion and re-upload. Metadata requires an existing matching Storage object and exact stored size, allowed filename extension, and at most three documents. Size is at most 20 MiB (20 × 1024 × 1024 bytes), matching the existing screen's “20 MB” limit.
- **Check-ins:** owners read/insert/update for their bookings; non-admin check-in/out requires approved status. The database supplies check-in/out times and permits only the first checkout; identity/check-in time cannot be rewritten by owners. Admins can manage check-in records via insert/update. No client deletion.
- **Room reports:** owners read/insert their own open reports and edit `description` while the old status is open. After applying `supabase/RUN_008.sql` (identical to `supabase/migrations/004_report_image_path.sql`), an owner may also set `image_path` once when it is NULL/empty and status is `open`; later image-path changes and edits to every other column remain blocked by the database trigger. Admins retain their existing read/insert/update rights. No client deletion.
- **Notifications:** owners read their notifications and update only `is_read`; admins read/update all and may insert targeted notifications. The booking-status trigger can also insert notifications. No client deletion.
- Deactivated accounts retain profile read access but cannot use other protected data or upload files. Admin privileges also require `is_active=true`. SQL Editor administration runs as the database owner and bypasses RLS; this is how the first admin is promoted. Signup metadata cannot grant admin privileges.

## Storage

Use the Storage API for file operations, never insert/update/delete `storage.objects` manually. Supabase manages that table and already enables its RLS. Policies authorize paths by authenticated identity and database booking ownership; arbitrary client-supplied object owner fields do not grant access.

- **`booking-documents`** is private. Path: `<booking-owner-uuid>/<booking-uuid>/<filename.pdf|doc|docx>`. The booking must already exist. Its owner and admins can read, upload and delete. Storage limits files to 20 MiB and MIME types `application/pdf`, `application/msword`, and `application/vnd.openxmlformats-officedocument.wordprocessingml.document`; the upload policy also checks the extension. At most 3 stored objects per booking, including uploads without metadata. Uploads lock the booking to serialize the count. No upserts, renames or object updates. Upload first, then insert `booking_documents` with matching path and byte size. On metadata failure, remove the orphaned object via Storage. When replacing, delete the old metadata and object before uploading the replacement. Signed download URLs require owner/admin read authorization.
- **`room-images`** is public read (including anonymous downloads/listing); only admins can upload, update or delete. Only image MIME types are allowed. No custom size limit is added; the project's global Storage limit applies.
- **`report-images`** is private. Path: `<owner-uuid>/<report-uuid>/<filename>`. Only the owner can upload; the owner and admins can read, including signed URLs. No object update/delete policy is added. Pre-generate the report UUID and insert the report first; then upload the image and attach its path using the one-time open-report update enabled by `supabase/RUN_008.sql`. If upload fails, keep the report and retry with the same report UUID. Only image MIME types are allowed; the global Storage size limit applies.

Bucket MIME restrictions validate declared types, not full file contents. Storage and database operations are separate requests: a failed booking-document metadata insert can leave an orphaned object. Administrative cleanup can use the Dashboard. No service credentials are needed in either client. Keep the project's global upload limit at least 20 MiB to allow the full existing document allowance.

## API endpoints

Supabase exposes these tables through PostgREST at `/rest/v1/<table>` with the user's authenticated session and RLS. Availability of a method below is subject to the owner/admin restrictions above; denied operations remain denied even if the client supplies a different role or user ID.

- `profiles`: GET, PATCH.
- `buildings`, `rooms`, `facilities`, `room_facilities`: GET; admin POST/PATCH/DELETE.
- `bookings`: GET, POST, PATCH (owner cancellation; admin updates).
- `booking_documents`: GET, POST, DELETE.
- `check_ins`: GET, POST, PATCH.
- `room_blocks`, `booking_rules`: GET; admin POST/PATCH/DELETE.
- `room_reports`: GET, POST, PATCH.
- `notifications`: GET, PATCH; admin POST.
- `/rest/v1/rpc/is_admin` and `/rest/v1/rpc/is_active_user`: GET/POST, no arguments, authenticated only. They return booleans for the current account. Private trigger/upload helpers are not API endpoints.
- `/rest/v1/rpc/get_room_busy_slots`: POST, Phase 2b migration, authenticated only. Takes a text room ID and a timestamp range; returns only busy interval boundaries.

Auth signup/login/logout/session refresh use Supabase Auth (`/auth/v1/...`); Storage uses `/storage/v1/...` for upload, download, signed URLs and deletion, with the same session. No custom server endpoint or privileged client credential is introduced.

## Seed and remaining input

The seed contains five buildings, six rooms, eight distinct facilities, 18 room/facility assignments and the three approved rules. Every room is active, including R003; its original static `isAvailable=false` is documented in the seed. **TODO(user):** provide verified building/room coordinates; supply floors, descriptions and room images when known. Unknown coordinates are `NULL`, not fabricated campus locations.

## Verification

The complete migration executed successfully as one batch in a temporary PGlite PostgreSQL runtime with the real `btree_gist` extension and minimal Supabase Auth/Storage schema stubs. The seed was executed twice to verify repeatability. SQL/security checks covered signup roles, first-admin promotion, RLS isolation, field/status tampering, cancellation timing, booking rules, overlap/maintenance rejection, notifications, check-in/out, attachment paths/counts and private/public storage visibility. The SQL was also reread for syntax and dependency order: extensions, enums, tables, functions, triggers, policies, buckets and Storage policies.

This did not connect to the live project, exercise the Storage HTTP service's MIME/size enforcement, or test concurrent sessions. Those require verification on Supabase after the scripts are applied. Flutter analysis/tests were not run: this phase changes only SQL and documentation and the authorized Flutter inspection was limited to the two specified files.

References: [Supabase Storage access policies](https://supabase.com/docs/guides/storage/security/access-control), [bucket restrictions](https://supabase.com/docs/guides/storage/buckets/creating-buckets), [PostgreSQL ranges and exclusion constraints](https://www.postgresql.org/docs/current/rangetypes.html).


### Report image retry migration

Run `supabase/RUN_008.sql` in the Supabase SQL Editor to enable report-image retry after a report has been inserted. It replaces the report guard trigger function so an owner can attach a correctly scoped `<owner-uuid>/<report-uuid>/<filename>` path exactly once while the report remains open. The function continues to protect all other report fields and preserves admin behavior. The same SQL is checked in at `supabase/migrations/004_report_image_path.sql`.


## UTS timetable integration (RUN_010)

Run only `supabase/RUN_010.sql` after the existing migrations (including rooms_busy_today). The equivalent migration is `006_timetable.sql`; do not run both. No SQL was executed by the agent.

Source: public UTS room timetable, semester 2026/27SEP, manual export of the week 2026-12-07–2026-12-13. `docs/timetable_public/` contains 33 physical CLASS, DR, THEATHER and COMP LAB rooms and 619 sanitized class records. Exact source room identifiers, including trailing spaces, are preserved. Unknown building coordinates stay NULL (TODO(user)); ambiguous source locations retain their source names.

`timetable_settings` stores snapshot metadata and inclusive validity dates. Migration `20261210083142_verified_timetable_guard.sql` restricts the existing snapshot to 2026-12-07–2026-12-13 and prevents extending its validity past its source week. `timetable_rooms` maps application rooms to exact source IDs and coverage; `timetable_schedules` stores weekday, minute boundaries, course and group only. All three tables allow active authenticated reads and admin-only writes with RLS. The Timetable admin page edits validity and room visibility. Sample rooms and buildings are deactivated, retaining booking references.

The snapshot covers only its selected week in Asia/Kuala_Lumpur; no recurrence in later weeks is assumed. Outside that week, class availability is unknown and new bookings are rejected. Source coverage is 08:00–23:00. The source excludes overlapping semesters and cannot establish live vacancy or access permission. Obtain verified data for subsequent weeks from the university.

`get_room_busy_slots` keeps its arguments and authenticated permission, adding `source` (booking, block, class). PostgreSQL requires drop/recreate to extend its return type. It partitions overlapping intervals into disjoint segments, prioritizing class then block then booking so duration is never counted twice. A zero-duration `unknown` marker carries missing coverage, including empty dates. Clients must not interpret it as a booking. `get_available_rooms` keeps its return signature and excludes unknown dates and timetable conflicts. `rooms_busy_today` includes classes and conservatively treats unknown days as occupied. Booking writes reject class overlaps with SQLSTATE 23P01 inside validity dates; half-open boundaries allow back-to-back classes.

Privacy: never store/import raw labels or staff/lecturer text. The entire original `docs/timetable/` export is ignored by Git. Publish only the sanitized package. Offline busy snapshots retain source and unknown markers, are user-scoped, and cannot authorize an offline booking. Online availability always refreshes from the server; saved occupancy may be stale.
