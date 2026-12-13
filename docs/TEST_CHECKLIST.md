# Manual QA checklist

Use two test accounts: one active student or lecturer and one active admin. Create accounts and assign the admin role only through the documented trusted SQL Editor procedure. Complete the Supabase scripts listed in the root README first. Record device model, Android version, account roles, date, result and screenshots at each checkpoint (**TODO(user):** attach screenshots and team test records).

## 1. Secure authentication

- [ ] Register a new student with valid fields; confirm a profile is created and the app opens the dashboard.
- [ ] Log out, sign in with the new credentials, force-close/reopen the app, and verify session restoration.
- [ ] Check invalid password, duplicate email, weak password, and offline login show clear errors without opening protected screens.
- [ ] Sign in as an admin to the mobile app; confirm it signs out and directs the user to Web Admin.
- [ ] If an account is deactivated, confirm it cannot access protected records or upload.

## 2. BLoC dashboard and backend data

- [ ] Confirm dashboard booking counts, upcoming booking cards, and unread notification count match the signed-in account's backend data.
- [ ] Approve or cancel a booking in Web Admin while the student app is open; verify dashboard state updates after the Realtime event.
- [ ] Verify loading, empty and retry/error states with a fresh account and a temporarily unavailable connection.

## 3. Location-aware rooms

- [ ] Allow location access; open the campus map and verify the user-location marker and seeded room/building markers.
- [ ] Deny location permission once; verify the app explains the fallback and keeps the map usable.
- [ ] Permanently deny location permission; verify the app does not loop a permission prompt and offers the device Settings route/fallback.
- [ ] Choose a time slot and nearest-room flow; confirm busy rooms are excluded and distances sort consistently.
- [ ] Turn off device location services; verify a clear fallback to the configured campus center.

## 4. Report submission, camera/gallery and validation

- [ ] On **Report Room Problems → New Report**, submit with no room/category and with descriptions below 10 characters; verify field messages and no row is created.
- [ ] Test a 500-character description and a 501-character description; confirm only the allowed length submits.
- [ ] Choose **Camera**, grant permission, take a JPG/PNG/WebP photo, and verify the resized preview appears. Remove it, then repeat with **Gallery**.
- [ ] Deny camera/photo access; verify a clear permission message and that the form remains usable. Change permission in Settings and retry.
- [ ] Try an unsupported file and an image larger than 5 MB; verify validation rejects them. Confirm the accepted image is reduced to at most 1600 px and uploaded as a JPEG at quality 80.
- [ ] Submit online; confirm one open report appears under **My Reports** with room, date and photo. Reopen details and verify the signed image URL loads.
- [ ] Exercise upload retry by temporarily denying Storage insert for the report-images bucket, submit one report with a photo, restore access and tap **Retry Upload**. Confirm the report is retained, photo attaches, and no duplicate report is created.

## 5. Offline cache and online/offline handling

- [ ] While online, load rooms, My Bookings, notifications, profile and My Reports so each has a saved snapshot.
- [ ] Enable airplane mode; verify the offline banner and saved list/detail data for rooms, bookings, notifications, profile and reports.
- [ ] While offline, try booking creation, cancellation and report submission; confirm a clear “Needs internet” message and no silent queue or duplicate.
- [ ] Restore network; verify caches refresh with server data and stale/offline indication clears.
- [ ] Log out, then inspect the app as the next account; verify the previous user's cached records are not shown.

## 6. Asynchronous notifications

- [ ] Grant Android notification permission and keep the student app signed in.
- [ ] In Web Admin, approve the student's pending booking. Confirm the `notifications` row is created once, unread count updates, and an OS notification appears.
- [ ] Tap the notification and verify it opens the in-app notifications list; mark it read and verify the unread count changes.
- [ ] Verify a reminder is scheduled for an approved upcoming booking and is removed when the booking is no longer eligible.
- [ ] Deny Android notification permission; confirm app screens remain functional and the OS notification is suppressed without a crash.

## Additional graded behavior and release QA

- [ ] Attempt overlapping bookings for the same room/time from two users or sessions; confirm the database rejects one. Confirm adjacent half-open time slots are allowed.
- [ ] In Web Admin, sign in as admin and verify dashboard, booking request approval/rejection with note, rooms, facilities, users and room report status update.
- [ ] Sign in to Web Admin as a non-admin; confirm access is denied and the user is signed out or returned to login.
- [ ] Install the signed release APK on a phone, launch it, log in, and repeat the critical room browse, booking, report and notification paths.
- [ ] Save device/build details and screenshots for the final technical report (**TODO(user)**).
