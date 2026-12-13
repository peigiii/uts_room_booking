Sanitized manual public UTS timetable snapshot: semester 2026/27SEP, week 7–13 Dec 2026.

## Semester projection added 13 Dec 2026

**Automatic updating is now deployed.** The original one-time horizon below is historical. The backend now rechecks the public source daily and rolls coverage to the next 30 days within the approved teaching phase; see [Automatic timetable updates](../AUTOMATIC_TIMETABLE_SYNC.md). The static JSON below remains a reproducible sample, not the live rolling source of truth.

`semester_projection.json` adds 2,496 **derived** class occurrences for 14 Dec 2026–12 Jan 2027, using the published semester weekday template. This is not a collection of independently verified future-week exports. The original `metadata.json`, `rooms.json` and `schedules.json` retain their original snapshot scope.

All 33 physical bookable room pages were fetched again on 13 Dec; all parsed successfully. The 619 sanitized weekday records match the live database exactly (sorted-content MD5 `d6fff56d1511baa83b8f55d311100e4a`). Raw staff labels and session cookies are excluded from the public projection.

School evidence: [semester master timetable](https://uts.timetablehub.com/), [official timetabling guidelines](https://cqa.uts.edu.my/wp-content/uploads/2024/08/Time-Tabling-Guidelines-UTS-AAR-P11-TTG-Rev-00.pdf), and [official academic calendar](https://uts.edu.my/storage/2025/12/Undergraduate-Academic-Calendar-2026-2027.pdf). The guidelines describe a semester timetable finalized after registration; the calendar's indexed text lists teaching from 7 Dec to 24 Jan. Direct retrieval of the university PDFs returned HTTP 403; the documentary evidence used is their search-index text, not a downloaded/fully inspected PDF. The postgraduate research calendar is an activity calendar and was not imported as room occupancy.

The public site's hidden `week` field does not provide reliable date selection. `future_coverage_check.json` records that limitation; it remains valid evidence against treating parameter changes as separate weekly exports. The new projection is explicitly a different data basis. Other semesters and last-minute changes are not established by this source.

The hosted backend now uses `coverage_mode=semester_weekly_projection`, with validity 7 Dec–12 Jan. Christmas (25 Dec) and New Year (1 Jan) remain unconfirmed exceptions. Outside the configured period, unknown behaviour is preserved. Existing class, maintenance, capacity, booking conflict and admin-approval checks remain authoritative. No existing bookings were modified.

Applied migration: `20261213050800_semester_weekly_projection.sql`. Its atomic assertions check the verified source digest, future coverage, class conflicts, free intervals, holiday exclusions and end boundary. `supabase/tests/semester_projection.sql` also verified a future pending request can be inserted and rolled back; class/holiday/out-of-range writes are rejected. Existing booking count remained seven.

Validation: 207 Flutter tests, 8 Node timetable/projection tests, Flutter static analysis and admin TypeScript checking passed. The updated Android debug APK includes the weekly-timetable explanation. This is a one-time import for the current 30-day horizon, not an automatic timetable synchronization service. Reverify and explicitly extend the documented range before its end.

For the standalone JS reference pass `projection: package.metadata` to `available(...)` when using this projection; it reports `status: 'projected'`. The original default remains the verified snapshot range.

## Original verified snapshot
33 physical CLASS/DR/THEATHER/COMP LAB rooms, 619 source class records.
Room identifiers retain trailing spaces. Staff labels are excluded.
The snapshot is valid only for the exported week, 7–13 Dec 2026; it must not be repeated into later weeks without verified data.
Coverage is 08:00–23:00 campus time; outside coverage is unknown. Absence of a class cannot establish live vacancy or access permission.
Run `node --test test/timetable_public_test.mjs` for the reference overlap tests.
Only RUN_010.sql is intended for manual database installation; do not import these files separately.

Reverified all 33 public room pages on 10 Dec 2026 using a public guest session. One Thursday MTM 3373/G01 class in BUSINESS MANAGEMENT ROOM changed from 17:00-20:00 to 15:00-18:00. Migration `20261210084616_refresh_verified_class_time.sql` applies this correction after the coverage guard migration. All 619 live records match the fresh download on room, weekday, start/end minute, course and group. See `verification.json`. This verification does not extend coverage past 13 Dec 2026.
