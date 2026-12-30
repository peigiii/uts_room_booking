# Public timetable sample

This directory contains a sanitised export of the UTS room timetable for semester 2026/27SEP, covering 7–13 December 2026. It includes 33 physical CLASS, DR, THEATHER and COMP LAB rooms and 619 class records. Room identifiers retain significant trailing spaces; staff labels and session cookies are excluded.

These files are test and provenance samples. The configured backend uses [automatic timetable updates](../AUTOMATIC_TIMETABLE_SYNC.md) for rolling coverage.

## Original export

`metadata.json`, `rooms.json` and `schedules.json` describe the exported week. Daily coverage is 08:00–23:00 campus time. Missing coverage is unknown; an empty class slot alone does not confirm live vacancy or permission to use a room.

All 33 room pages were rechecked on 10 December 2026. BUSINESS MANAGEMENT ROOM's Thursday MTM 3373/G01 class changed from 17:00–20:00 to 15:00–18:00. Migration `20261210084616_refresh_verified_class_time.sql` applies that correction. The comparison in `verification.json` matched all 619 records by room, weekday, start/end minute, course and group.

Install the original sample with `supabase/RUN_010.sql` or its equivalent migration, not by importing individual JSON files.

## Semester projection

`semester_projection.json` contains 2,496 derived occurrences for 14 December 2026–12 January 2027. It repeats the published weekday template within the configured teaching period; it is not a set of independently downloaded future-week timetables.

The 13 December recheck parsed all 33 room pages. The 619 sanitised weekday records matched the database at that time, with sorted-content MD5 `d6fff56d1511baa83b8f55d311100e4a`. `future_coverage_check.json` records why changing the public site's hidden `week` parameter was not treated as an independent weekly export.

Migration `20261213050800_semester_weekly_projection.sql` introduced the initial projection. Christmas and New Year remain unconfirmed exceptions, excluded from booking coverage. The later automatic-sync service recomputes the horizon within the approved teaching period; the original 12 January end date describes this sample only.

## Source records and checks

The source records refer to the [semester timetable](https://uts.timetablehub.com/), [UTS timetabling guidelines](https://cqa.uts.edu.my/wp-content/uploads/2024/08/Time-Tabling-Guidelines-UTS-AAR-P11-TTG-Rev-00.pdf) and [academic calendar](https://uts.edu.my/storage/2025/12/Undergraduate-Academic-Calendar-2026-2027.pdf). The university PDFs returned HTTP 403 during collection, so the calendar and guideline references relied on indexed text. The full PDFs were not inspected. The postgraduate research activity calendar was not imported as room occupancy.

Run `node --test test/timetable_public_test.mjs test/semester_projection_test.mjs` from the root for the sample overlap and projection tests. The standalone `available(...)` reference takes `projection: package.metadata` to return `status: 'projected'`; its default is the original exported-week range. SQL checks are in `supabase/tests/semester_projection.sql`.
