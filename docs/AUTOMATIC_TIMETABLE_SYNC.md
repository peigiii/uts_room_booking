# Automatic timetable updates

Deployed to the existing Supabase backend on 13 December 2026. The mobile RPC signatures, booking tables, approval process, capacity checks, room blocks, check-in/out and offline restrictions are unchanged.

## Schedule and coverage

`smartroom-timetable-sync` runs every five minutes through Supabase `pg_cron`. Database functions use `Asia/Kuala_Lumpur` to decide the calendar day. The first check after a new local day starts a fresh source download. Further checks that day are idle after successful completion; failed work retries after ten minutes. Successful batches immediately enqueue the next batch so a full refresh does not wait thirty minutes between chunks.

The validity end is recomputed as `min(local_today + 30, approved_teaching_end)`. It is no longer fixed to 12 January. For example, on 14 December the target becomes 13 January. The current documented teaching phase ends on 24 January 2027; holiday exceptions remain excluded.

This is **rolling coverage within an approved teaching phase**, not a guarantee of verified room availability on every future date. Examination weeks, holidays and a new semester require a matching source timetable and approved calendar. The admin page displays an explicit coverage-gap warning as soon as the rolling target extends beyond the approved teaching phase. It does not silently extrapolate classes into a new phase.

## Worker and atomic publication

`supabase/functions/timetable-sync` reads only the public UTS timetable with an in-memory guest cookie jar. It fetches six rooms per invocation, with at least 1.5 seconds between room requests. All 33 registered rooms must parse successfully before publication.

Parsing validates the selected semester, exact room identifier, complete Monday–Sunday table, 08:00–23:00 header, cell spans and course/group format. Cookies and staff labels are never persisted. Room identifiers retain significant spaces. Source text never becomes executable instructions.

Each daily run has an exclusive lease. Expired workers cannot publish after another worker has reclaimed the batch. A run is pinned to its source semester; a semester change mid-run moves it to review and prevents mixing records from different semesters. The current source semester must match the last verified semester before coverage can be advertised.

Results are staged in `app_private.timetable_sync_runs`. The final transaction locks parent rooms in booking-trigger order, checks abnormal record-count changes and conflicts with existing pending/approved bookings, saves the previous class snapshot, and replaces timetable rows atomically. Existing bookings and notifications are never cancelled or rewritten by the updater. A source/booking collision or an unusually large change requires admin review; the prior published data remains in place.

Every successful publication records its run ID, source-check time and a newly computed sorted-content digest. The original exported-week metadata remains historical; `sync_snapshot_id`, `sync_last_success` and `verified_content_md5` describe the current automated publication. Run history and rollback snapshots are retained for 60 days.

## Failure behaviour

- A network, source-format or semester error publishes no partial data. The next eligible scheduler check retries.
- Previous complete data remains available. Rolling extension stops if the last successful source check is over 72 hours old; it is not extended indefinitely from stale data.
- The admin Timetable page displays progress, last successful refresh, failure codes, covered/target dates and the approved teaching end. It polls status every 30 seconds while open.
- Admins can explicitly retry failed/review runs after addressing the cause. A retry re-fetches review candidates and re-runs conflict validation; it does not bypass any booking rule.
- A new semester/calendar must be configured from an approved official source. Do not extend the calendar dates simply to hide Unknown. If configuration changes during an in-progress run, allow the run to reach review and restart against the matching semester; the next local day also starts a new pinned run.

The admin changes have been built locally. This repository has no configured public deployment URL for the web admin; deploy its normal build through the project's existing hosting workflow to show those controls in a hosted admin site. Backend scheduling is already active independently of that web deployment and of the developer's computer.

## Authentication

The scheduler token is generated inside Postgres and kept in Supabase Vault. `pg_net` sends it only to this project's worker. The worker first calls a service-role-only claim RPC to authenticate that token, before fetching any source data. `verify_jwt=false` is intentional because this endpoint uses its own scheduler authentication. Missing and incorrect tokens return HTTP 401.

No service-role key or scheduler secret is stored in source files or sent to the mobile/admin client. The service key comes from the Edge runtime environment. Run/staging tables and token helpers are private and unavailable to anonymous/authenticated clients. The two admin RPCs independently check the database-backed admin role.

## Verification

The first hosted run completed all six batches with HTTP 200, parsed 33 rooms and published 619 sanitized intervals. The pre-existing seven bookings remained unchanged. Two subsequent scheduled cron executions succeeded and did not re-download an already completed day.

Checks performed:

- 15 Node parser/handler/timetable tests: source changes, incomplete tables, overlaps, exact source IDs, cookie handling, authentication, idle runs, complete batches and private-error suppression.
- `supabase/tests/automatic_timetable_sync.sql`: rolling dates, teaching cap, permissions, bad credentials, exclusive/expired leases, source failures, semester changes, atomic publication, existing-booking collision preservation, provenance and idempotency. All test data/network requests are rolled back.
- `supabase/tests/semester_projection.sql`: a free pending request can still be created and rolled back; class, holiday and out-of-range requests are rejected.
- All 207 Flutter tests passed. The web admin TypeScript/Vite build passed.

The mobile app needs no reinstall for the scheduled backend updates. It sees refreshed data through the existing online availability requests.

Reference: [Supabase scheduled Edge Functions](https://supabase.com/docs/guides/functions/schedule-functions).
