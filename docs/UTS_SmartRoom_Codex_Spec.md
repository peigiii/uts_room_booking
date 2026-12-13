# UTS SmartRoom: Flutter build spec

Build a Flutter (Material 3, standard widgets only) Android app "UTS SmartRoom": room booking for students and lecturers at University of Technology Sarawak. Light mode only. Design baseline 360x800 dp. All UI copy in English.

## Workflow
- Screenshots show layout and mood only. All colors, radii, sizes and spacing come from THIS file. If image and text conflict, text wins.
- Reuse the same components everywhere. No per-screen custom styles.
- Phase 1: theme + shared widgets + a gallery page showing every widget state. Wait for confirmation before building screens.
- Use hardcoded mock data in `lib/mock`. Layout: `lib/theme`, `lib/widgets`, `lib/screens`, `lib/models`, `lib/mock`.
- Placeholders in screenshots: gradient blocks = image placeholders (keep an `imageUrl` param); checker pattern = real QR via `qr_flutter`; hand-drawn icons = Material Icons; simplified map = CustomPaint.

## Product rules
Used between classes, one-handed, in a hurry: last-minute booking in under 4 taps. Bookings need admin approval, so status and next steps matter. Location = building + level + walk minutes. Offline loop: QR, check-in, check-out. Time is the hero visual, bigger than photos. Mood: calm campus utility, like a transit app. Avoid: purple gradients, glass effects, heavy shadows, grey outlines on every box.

## Colors
- primary `#1F4E79`, onPrimary `#FFFFFF`, primaryContainer `#D6E6F5`, onPrimaryContainer `#0F2A44`
- accent amber `#F2A900`: ONLY countdown, "now" tick, selected time slot; max one per screen
- background `#F7F9FB`, tonal `#EEF2F6`, card `#FFFFFF` (separate by tone, no outlines)
- text `#1B2430` / `#5B6573` / `#8A93A0`; busy `#D5DAE0`; error `#B3261E`
- Status chips (dark text, tint background, icon, never color alone):
  - Pending `#8A5A00` on `#FFF1CC`, icon schedule
  - Approved `#1E6B3C` on `#DFF3E6`, icon check
  - Rejected `#B3261E` on `#FCE4E1`, icon close
  - Cancelled `#5F6670` on `#ECEEF1`, icon block
  - Completed `#4A6572` on `#E2EAEE`, icon done_all
- Report chips: Open = Pending colors; In progress `#4A6572` on `#E2EAEE`; Resolved = Approved colors
- Offline banner `#4A6572` on `#E2EAEE`; Snackbar background `#1B2430`, white text, action `#D6E6F5`

## Type
Plus Jakarta Sans (fallback Roboto). Only these sizes: Display 32/40, Title 20/28, Body 15/22, Label 13/18, Caption 12/16. Weights 400/500/600 only. Tabular figures for all times and numbers. One bold (600) line per card.

## Shape and space
4dp grid. Card radius 20, button radius 16 (height 52), input radius 14 (height 48), chips fully rounded (filter/choice height 36, status chip height 24), search bar pill height 48, bottom sheet top radius 28, dialog radius 28. Screen margin 20, card padding 16-20, section gap 24. Min touch target 48. No elevation (only a very light shadow on bottom nav and sticky bars).

## Shared widgets
- PrimaryButton / TonalButton / AppTextButton: default, pressed, disabled (opacity .45), loading
- StatusChip
- FilterChip / ChoiceChip: selected = solid primary + white text, else `#EEF2F6`
- TimeSlotChip: h40, r12; free `#D6E6F5`; busy = disabled + lock icon; selected = amber; adjacent selected slots joined
- DateChip: 56x72, r16; selected solid primary; "Today" label; dot if availability
- AvailabilityRibbon: 08:00-18:00, 8dp high; free `#D6E6F5`, busy `#D5DAE0`, selected amber, small amber "now" tick; sizes mini / medium / interactive
- RoomCard: 72x72 photo r16, name 600, "Block B · Level 1", capacity, 2-3 facility icons, walk minutes, availability badge top right, mini ribbon along the bottom
- BookingCard: line 1 date/time most prominent, line 2 room + status chip, secondary info, optional file chip, status-dependent buttons
- AppTextField: default, focused (2dp primary border), error (2dp error border + red text), helper
- AppSearchBar
- AppBottomNav: Home, Rooms, Bookings, Profile; height 72; selected = 56x28 primaryContainer pill + 600 label
- AppTopBar: title + 48x48 round `#EEF2F6` bell with red unread badge
- AppBottomSheet: drag handle 40x4 `#D5DAE0`
- StickyActionBar, OfflineBanner, AppSnackBar (optional Undo), SkeletonBox (shimmer `#E3E8EE`), EmptyState
- FileRow: type icon, name, size, remove; uploading progress bar; error text
- QrFrame: white card, 200dp QR
- AppDialog
- Campus line-art illustration for all empty/error states: primary-blue strokes on `#EEF2F6` rounded block; two buildings with windows and door, a tree, a ground line

## Navigation
4 bottom tabs. Notifications = bell in top bar. Campus map = List | Map toggle inside Rooms.

---

# Screen notes (send with each screenshot)

Format: `Screen: <name/state>. Reuse shared widgets. Notes:`

## HOME
- Top bar "Good afternoon, Aisyah" + "Thursday, 26 Nov" + bell badge 2.
- Hero full-width primary button, height 72, "Find a room now" with subtitle "Nearest available · 3 min walk".
- Next-booking card on primaryContainer: "starts in", countdown "25" in Display with "min" (amber only on the number or a thin bar), "Meeting Room 2.01", "Block A · Level 2", "26 Nov · 14:00–15:30", Approved chip, mini ribbon, buttons "Check in" (enabled only within 10 min of start, helper "Opens 10 min before") + tonal "View QR".
- Three tonal count tiles, height 72: Pending 2, Approved 1, Upcoming 3.
- Quick actions "Report a problem", "Campus map".
- Empty: illustration, "No upcoming bookings", "Rooms near you are free right now", "Book a room". Loading: skeletons.

## ROOMS
- Search "Search room or building" + List | Map toggle; chips Available now (selected), Type, Building, Facilities, Capacity; 5 RoomCards (Meeting Room 2.01, Discussion Room B1.04, Lecture Hall LT3, Computer Lab C2.10, Library Study Room 5).
- Availability badges: Free now (green), Free at 15:00 (amber tint), Busy until 16:00 (grey).
- Filter sheet: handle, "Filters", Type and Building choice chips, Facilities multi-select chips with icons, Capacity "10+ people", sticky footer "Reset" + primary "Show 12 rooms".
- Map: CustomPaint calm campus (tonal land, light-blue paths, rounded building blocks), pill pins (green free, amber soon, grey busy), blue "You are here" dot, larger selected pin, bottom card with info + Directions icon button + "View room".
- Loading: 3 shimmer cards. Empty: "No rooms match your filters", "Try a different time or building", "Clear filters".

## ROOM DETAILS
- 240dp photo with bottom gradient scrim, white name + "Block A · Level 2", translucent round back/share buttons.
- Content sheet overlaps photo by 24, top radius 28: "Up to 12 people", facility chips with icons, "Today" card with medium ribbon and "Free 10:00–12:00 and 14:00–18:00", "Location" card with map thumbnail, tonal "Directions", "3 min walk from you".
- Sticky primary "Book this room".

## PICK TIME (3 states)
- Top bar room name + "Pick a time". 14-day DateChip strip. Rule line "Max 3 hours · up to 30 days ahead".
- White card: interactive ribbon + 4-per-row grid of 30-min TimeSlotChips. First tap = start, second = end, busy slots not tappable.
- Sticky bar: "Thu 26 Nov · 14:00–16:00 · 2 hrs" + primary "Continue".
- Nothing selected: Continue disabled, "Select a start and end time". Violation: inline error "Maximum 3 hours per booking", Continue disabled.

## BOOKING FORM
- "Booking details". Summary card (primaryContainer): thumbnail, room, location, date/time, text button "Change".
- Purpose (multiline, helper "e.g. FYP group discussion"); Participants stepper, hint "Capacity: 12", error "Exceeds capacity of 12".
- Supporting documents: dashed tonal upload area "Upload PDF, DOC or DOCX", helper "Max 3 files · 20 MB each"; FileRows (normal, uploading with progress, error "File too large").
- Info block: "Max 3 hours per booking, up to 30 days ahead. Requests are reviewed by the admin, usually within 1 working day."
- Sticky primary "Submit request". Validate: purpose required, participants <= capacity, max 3 files, 20 MB each, PDF/DOC/DOCX only.

## SUBMITTED
Centered illustration with amber clock accent (the only amber), "Request submitted", "We'll notify you when the admin reviews it." Summary card with Pending chip. "What happens next": 1 Admin reviews your request, 2 You get notified, 3 Check in with your QR. Primary "View booking", text "Back to Home".

## BOOKINGS
- Title, tabs Upcoming | Past (selected = 3dp primary underline). One shared BookingCard.
- Actions by status: Approved near start = primary "Check in" + tonal "View QR"; Approved later = tonal "View QR" + text "Cancel"; Checked in = primary "Check out"; Pending = text "Cancel request"; Rejected = text "View reason"; Completed / Cancelled = none.
- Past grouped by date headings. Empty: "No upcoming bookings" + "Book a room"; "No past bookings yet". Loading: 3 skeleton cards.

## BOOKING DETAILS (Pending / Approved / Checked in / Rejected)
- Header: location, room, large date/time, status chip.
- Vertical timeline in white card: Submitted → Approved (or Rejected, red end) → Checked in → Completed. Done = solid primary dot + timestamp; current = white dot with 3dp primary ring + 600 text; future = `#D5DAE0` dot + muted text; Rejected = error-colored dot and text.
- Tonal "Admin note" card (text, reviewer, time). Documents list.
- QR card only when Approved: white, centered 200dp QR, "Show this at the room to check in", code "SR-240826-0142".
- Checked in: sticky "Check out". Destructive text "Cancel booking" (error color) opens dialog: "Cancel this booking?" / "This can't be undone." / "Keep" + "Cancel booking" (error background).

## NOTIFICATIONS
- Title, text "Mark all read". Headings Today / Earlier.
- White rows r16, padding 16, gap 8, no dividers: 40dp round status-tinted icon, text (Label), relative time, unread dot 8dp primary + 600 text.
- Examples: approved ("Meeting Room A, 26 Nov 08:00–09:00 has been approved"), rejected with reason snippet, reminder "Starts in 15 min, tap to view QR", cancelled by admin. Tap opens booking details. Empty: "You're all caught up".

## REPORT A PROBLEM
- Room selector (opens sheet); category ChoiceChips Projector, Air-con, Lighting, Furniture, Cleanliness, Other; description with counter "0/300"; photo block "Camera" + "Gallery" tonal buttons, 52x52 preview with remove icon; sticky "Submit report".
- "My reports" cards: thumbnail, room · category, short description, date, chip Open / In progress / Resolved. Empty: "No reports yet".

## PROFILE
- 88dp avatar "AN" on primaryContainer, "Aisyah Nabila", role chip "Student". Tonal grouped card: Student ID "UTS2023-04512", Email "aisyah@students.uts.edu.my" (read-only, lock icon). Primary "Edit profile", tonal "Log out".
- Edit profile: email disabled, helper "Email can't be changed", sticky "Save". Logout dialog: "Log out?" / "You'll need to log in again to book rooms." / "Stay" + "Log out".

## LOGIN / REGISTER
- Logo 64x64 r18 primary with white clock glyph, "UTS SmartRoom", "Find and book a room in a few taps". Email, Password (show/hide), primary "Log in", "Forgot password?", "New here? Create an account".
- Errors: "Enter a valid email", "Password must be at least 8 characters", failed-login banner (`#FCE4E1` background, error text) "Login failed. Check your email and password."
- Register: Full name, Email, Student / Lecturer segmented (switches ID label to Staff ID), ID, Password with strength hint, Confirm password, terms checkbox, primary "Create account", inline validation.

## SYSTEM STATES
- Offline: banner "You are offline. Showing saved data." above Rooms list; booking actions disabled with helper "Booking needs an internet connection".
- Error: illustration, "Something went wrong", "We couldn't load your bookings", primary "Try again".
- Location denied: illustration, "Location is off", "Turn it on to see rooms near you and walking distance", primary "Open settings", text "Browse without location" (hides walk minutes).
- Snackbars: "Booking cancelled" + Undo; "Couldn't submit. Try again".

---

# Final self-check prompt (send after all screens are done)
List every hardcoded color, font size, radius, and spacing value that does not come from the theme, and fix them. Then list any widget duplicated across screens and replace it with the shared one.
