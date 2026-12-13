# UTS SmartRoom — mobile UI

Current visual direction: 12 Dec 2026, unified around the original Voyo screens at the user's request. Applies to the Flutter app. The earlier passes established the booking, offline and navigation behaviours retained below.

## Direction

Visual references: original [Voyo Home](https://www.figma.com/design/KO0OhhPEUUYctW5ySpPeLj/?node-id=22-2), [Booking summary](https://www.figma.com/design/KO0OhhPEUUYctW5ySpPeLj/?node-id=72-2), [Profile](https://www.figma.com/design/KO0OhhPEUUYctW5ySpPeLj/?node-id=57-2) and [Select dates](https://www.figma.com/design/KO0OhhPEUUYctW5ySpPeLj/?node-id=106-104). These now take priority for surfaces, cards, controls and visual depth. The file's SmartRoom boards remain useful for app-specific information and flow. Preserve real room data and existing eligibility; do not copy travel offers, payments, ratings or invented room photos.

UI UX Pro Max supplies Flutter layout, touch target and accessibility guidance. Its automatic palette suggestions did not fit the supplied boards and were not used. Retain bundled Plus Jakarta Sans and native interaction primitives. Colours below are implementation values visually adapted from the reference and checked for readability, rather than an asserted export of Figma variables. Use soft shadows, spacious rounded surfaces and the existing booking rules.

For date selection, the original [Voyo / Select dates](https://www.figma.com/design/KO0OhhPEUUYctW5ySpPeLj/?node-id=106-104) supplies the composition: a subtle lavender-to-rose canvas, a black active-date summary, a white floating calendar, compact circular month controls, coral selected day and an ink confirmation pill with coral arrow. Adapt this to a single room-booking day, rather than copying hotel check-in/check-out or flexible-date options.

## Tokens

- Primary/action: `AppColors.primary`, #19191C, with white foreground.
- Page canvas: subtle lavender-to-white-to-rose gradient through `VoyoCanvas`. Surfaces remain white. Card border: #E8E6E3; meaningful control boundaries: #89868F. Cards use low elevation; floating panels share a 24px blur, 8px vertical offset and 4.5% ink shadow.
- Warm summary surface: `AppColors.tonal`, #F4F3F0.
- Context: lavender #EBE5F5 with dark #352C43 foreground. Selected time cards and tabs are ink with white text; coral #F16B70 with dark #3C1018 foreground identifies selection checks and the circular arrow on primary buttons.
- Success: mint #DDF1E9 with #216452 text. Pending approval uses lavender with #625078 text.
- Selected navigation: #AD485B. Muted text: #66636B.
- Preserve success, pending, danger, cancelled and completed semantic colours and text labels.
- Font: bundled Plus Jakarta Sans, 400/500/600. No runtime font download.
- Page headings: 22/1.25. Functional section headings: 20/1.4. Room title: 16. Card title and body: 14. Supporting text: 12–13. Persistent form labels remain visible while typing; omit decorative uppercase metadata when the room name already conveys it.
- Spacing: use existing 4/8/12/16/24 tokens, with 16px screen gutters. Cards: radius 24, inputs and time cards: radius 18, buttons: radius 28 and minimum height 52; touch targets remain at least 48 logical pixels. Disabled actions use dedicated opaque surface/text colours rather than layered opacity.
- Ordinary content sections use headings and whitespace without enclosing cards or heading icons. Reserve warm grey containers for summaries, lavender for selected visits or meaningful guidance, and outlined containers for interactive room items or schedules. Facility metadata uses plain text. Avoid nested cards, numbered section badges and repeated explanations.

## Icons and assistant — 13 Dec 2026

- Use `AppIcons` from `lib/core/theme/app_icons.dart` for page icons. The shared Material outline set maps each meaning to one glyph; selected navigation keeps its filled counterpart. Map pins and state indicators keep their meaningful shapes. Default icons are 22px, button icons 20px, with existing compact metadata sizes and 48px minimum touch targets.
- Home and AI assistant share the same sparkle icon. Calendar, time, people, visibility and directions use the same glyph across screens; equipment icons share one facility mapping, including projector, microphone, whiteboard, computer, Wi-Fi and air conditioning.
- Assistant uses the shared gradient canvas, white example cards, ink user messages, white assistant messages, lavender mode guidance and a warm current-details summary. Room selection uses the shared ink/coral primary action. The composer stays above the keyboard; conversation and guidance scroll together.
- Search details retains validated manual entry and the shared date picker, and now offers the shared exact-minute time picker. Cancelling a picker keeps the draft, including a manually entered 24:00 end time. AI/basic-mode status, live availability, booking review and admin approval retain their existing behaviour.
- Assistant fixture renders: `output/assistant/assistant-start.png`, `assistant-results.png` and `assistant-details.png`. Generate with `flutter test --no-pub test/assistant_screen_test.dart --dart-define=ASSISTANT_PREVIEWS=true`. These are widget renders with test data.

## Page composition

- Home: compact greeting and notifications; next booking and its action; compact search card; assistant and campus utilities. Active bookings precede search, with a section-level link to all bookings. Check-in/out acts directly with progress/error feedback and disables repeated taps.
- Rooms: editable visit conditions first, search and map control, active filter values, result count and compact room cards. Availability is shown only when actually checked. The picker can return a different room to the existing form without discarding its draft.
- Pick a time: one date summary with a Change date action opening the shared Voyo date page, multi-hour toggle and a compact list of selectable times. Omit the step counter, duplicate date strip, ribbon and legend. After operating hours, start on the next day; past times collapse behind a toggle. A selected range includes its duration and visually joined rows. Unknown data has an explicit warning and retry and disables booking. Rules and timetable context remain in expandable disclosures.
- Booking details: compact borderless warm grey room/time summary, separate Change room / Change time actions outside it, plain required-field sections, a text upload action, one approval explanation, collapsible rules and a fixed submit action above the keyboard. Failed submissions retain entries and show recovery beside the summary. The participant stepper disables at the minimum and room capacity.
- Room details: room name and location first, unboxed essentials and plain facilities, selected visit when available, an outlined daily schedule, actual photo when present, and compact map/directions links. Omit missing-photo placeholders and the large embedded map. The booking action remains fixed; loading and error states retain the app bar and back navigation.
- Bookings: separate active and history views followed by white cards with real status, full date, time, room and capacity. Omit the redundant count and permanent offline explanation; actual offline restrictions remain contextual. Check-in/check-out and cancellation keep their existing eligibility. Expired bookings do not offer a QR entry from list cards.
- Reservation details: visit summary, next-step guidance, eligible QR, request timeline, admin note and documents in separate sections. The QR precedes the progress history. A fixed check-in/check-out bar follows the existing time windows, shows progress during submission, and remains disabled offline.
- Submission confirmation: success symbol, explicit pending-approval message, booking summary, next steps, and fixed actions to view the request or return to bookings.
- Notifications: clear page context, actual unread count, date grouping, and tinted unread cards. Read state remains distinguishable through text weight and an unread dot as well as background.
- Profile: centred identity card, university details, edit action and secondary logout link. Edit profile presents the immutable email as readable, selectable information, with existing validation and a fixed save bar.
- Reports: page context and clearly labelled room/category/description controls, followed by photo attachments; history uses the same page heading and card language. The native new-report/history tabs remain available.

## Verification and scope

### Original Voyo styling across the app — 12 Dec 2026

- Shared `VoyoCanvas`, `VoyoScaffold`, `VoyoSurface` and `VoyoAction` components now connect date selection with authentication, Home, room results/details, booking form/details/confirmation, bookings, notifications, profile/editing, reports, assistant and map controls. Navigation uses a rounded floating surface; app-bar icons use white circular controls.
- Native FilledButton, InkWell, NavigationBar, form and route behaviours remain underneath these components. Primary actions share an ink pill, coral circular arrow and subtle elevation. Secondary actions retain their actual purpose and handlers. No backend, repository, permission or approval rules were changed in this pass.
- Availability uses adaptive two-column cards, stacking with large text. Selected cards are ink with a coral check, while busy, class and unknown time retain distinct labels and disabled interactions. Existing range extension, conflict handling, past-time disclosure and retry remain in force.
- Search time editing uses a matching rounded sheet with 24-hour and minute wheels plus validated manual input. Every minute is selectable. Confirmation commits the value; cancellation returns no replacement. Existing visit validation still checks operating hours, duration and date eligibility after editing.
- `test/booking_time_picker_test.dart` adds six tests covering exact-minute wheel selection, manual validation, cancellation, three viewports/text scales and keyboard-visible confirmation. Existing product workflow tests follow the new time-sheet controls and retain their exact visit-time assertions.
- Verification: all 207 Flutter tests passed; `flutter analyze --no-pub` found no issues. Fixture previews under `output/voyo-unified` cover the main screens, date selection and time editing. Capture helpers enable actual soft shadows. These renders are test-data previews, not real-device or live-backend evidence.

### Original Voyo date selection — 12 Dec 2026

- Replace the default date dialog in room search, time selection and assistant details with `showBookingDatePicker`. The date remains provisional until confirmation; Back returns no change. Calendar and manual entry enforce the caller's existing date limits. Room search retains precise times and attendee count when changing the day.
- The shared page uses semantic day buttons with full-date announcements and selected state, Monday-first month grids, boundary-aware previous/next actions, optional manual entry, Reset and Today/Tomorrow shortcuts when in range. No dependencies were added.
- Date accent tokens: coral #F16B70 with dark #3C1018 foreground; accent text #AD3947. Dark foreground preserves readable small selected-day text. Lavender and rose glows and soft shadows are scoped to the date page.
- Search conditions now use compact outlined date/time fields with persistent labels and chevrons. Time fields sit together at ordinary sizes and stack with large text.
- `test/booking_date_picker_test.dart` adds eight checks for leap-year navigation, disabled date boundaries, cancellation, manual validation, four viewport/text-scale combinations and exact visit preservation. All 201 Flutter tests passed after this change. Current date-page fixture renders are in `output/voyo-date`; these are not real-device screenshots.

### Container and metadata correction — 12 Dec 2026

- Compare the actual container hierarchy with the supplied SmartRoom boards, including the unboxed room essentials and compact form summary. This supersedes the earlier adaptation's step counters, availability ribbon, facility chips, per-result availability badges and repeated page subtitles.
- Availability is communicated by the results heading after verification. The Available for visit switch remains in All filters; quick-book eligibility, unknown-data safeguards and exact visit criteria are preserved.
- The daily schedule clips to operating hours, merges adjacent equal states and distinguishes an occupied selected interval from a free selection. Long schedules expand through Show full day. Unknown availability never renders as Available and exposes a retry.
- `test/room_schedule_display_test.dart` covers overlapping bookings, partial selection, unknown-data retry and full-day disclosure. Existing date-selection and filter tests now follow the consolidated native picker and All filters paths.
- Current fixture captures are in `output/figma-structure`; generate them with the existing design-system and booking-improvement capture tests. They are Flutter widget renders, not real-device or production-backend evidence.
- Validation after this correction: `flutter analyze --no-pub` found no issues; all 193 Flutter tests passed. The final fixture capture run passed all 36 capture/workflow tests, including narrow layouts and enlarged text.

### Figma adaptation — 12 Dec 2026

- Home uses a compact product header, warm current-task card, lavender search panel, outlined assistant entry and campus-service tiles. Actions retain their original handlers and eligibility.
- Rooms use a compact editable visit summary and compact room cards. Requested facilities remain prioritized. Actual room photos remain available when provided. The later structural correction moves availability to the verified result heading and uses plain facility text.
- Time choices use horizontal lavender selection rows on phones and a two-column layout on wider screens. Continuous selections join vertically in a list and horizontally in a grid. Known free time, occupied/class time, selection and unknown data remain labelled separately.
- Booking summaries are warm grey, change controls are outlined pills, submission guidance is lavender, and successful submission is mint while still explicitly Pending approval. List tabs use the same pill treatment in bookings and reports.
- Large text: top-level app bars grow to fit the title; Home section actions wrap; bottom navigation grows with text. Rooms and Bookings omit the repeated secondary brand line at every size. No business text is silently truncated to force the reference's static frame dimensions.
- `test/figma_adaptation_test.dart` checks text/control contrast, actual page-title bounds at 1.6x/2x text, and all four navigation destinations at 2x text. Existing lifecycle, conflict, upload retry, offline, notification and draft tests remain in force.
- Export real Flutter widget renders with fixture data to `output/figma-voyo` using `flutter test test/design_system_test.dart test/ux_booking_improvements_test.dart --dart-define=SMARTROOM_CAPTURE_DIR=output/figma-voyo`. These are not production or real-device captures. Light theme remains the supported theme; this change does not claim a dark-theme audit.

### Booking UX review — 15 improvements, 10 Dec 2026

- Information hierarchy: Home keeps bookings above search in loading, empty and active states; availability and approval are distinguished before the form; room details query the selected visit date; facility summaries prioritize requested equipment and disclose the remaining count; filtered search and one-sentence assistant search have distinct descriptions.
- Visual guidance: the greeting is secondary to current tasks; the next booking uses a 22px schedule, 18px room name and subdued contextual label; capacity, availability and distance use 14px decision text; visit conditions have an explicit Edit action; room photos expand below visit essentials.
- Operation paths: first-time available-room searches require date/time/people confirmation, with valid confirmed criteria reused within the signed-in session and cleared on reset; verified results offer Book this time using the existing form and submission checks; type/building/facility chips open their own section, with All filters retained; distance sorting and map recentering explain location use before requesting permission; map navigation carries the exact visit, search, room filters and availability mode, while returning preserves list position.
- Unknown availability stays distinct from available results. Offline quick booking is disabled. Map availability failures have an explicit retry. Invalid or expired visit criteria cannot silently continue through quick booking.
- Regression coverage: `test/ux_booking_improvements_test.dart`, plus the existing workflow, booking lifecycle, offline, notification, draft and adaptive layout suites. The home-navigation test now completes the intentional first-search confirmation before checking the root navigation stack.
- Export fixture renders with `flutter test test/ux_booking_improvements_test.dart --dart-define=SMARTROOM_CAPTURE_DIR=output/ui-ux-15`. These are widget renders with test data, not live device or production booking evidence.

### Interaction refinement — round two

- Booking/profile edits trigger a contextual leave confirmation. Keeping edits preserves the current form; successful saving exits without a discard prompt. This protects the open form rather than persisting drafts across app restarts.
- Profile Save is disabled until data changes, and a failed save keeps inputs with an inline retry message.
- Room search waits for a 250ms typing pause, submits immediately from the keyboard, and has a labelled clear action. Clearing room filters preserves visit time, group size and availability mode; the empty-result reset explicitly clears both search and filters.
- The filter sheet fits its content up to 85% of screen height. Empty facilities sections are omitted. At narrow widths with enlarged text, actions stack vertically to keep the confirmation button accessible.
- Selecting later time tiles extends the existing range; selecting an earlier endpoint within it shortens it. A blocked or over-limit extension preserves the last valid range and explains the problem beside the action. Selection uses a native check icon.
- Request creation and attachment retries reject concurrent duplicate operations. Successfully uploaded files remain marked Uploaded and are skipped on retry, including when a subsequent metadata refresh fails. A saved request remains accessible from an incomplete upload form.
- `test/ux_round_two_test.dart` covers these interactions, including small portrait/landscape surfaces at 1.6x text. Use the existing `SMARTROOM_CAPTURE_DIR` flag to export six real overlay/interaction-state renders into `output/ui-ux-round-two`.

Use `flutter test test/design_system_test.dart` for narrow-screen rendering. To export real widget renders with test fixture data, add `--dart-define=SMARTROOM_CAPTURE_DIR=output/ui-redesign/after`. The capture run uses 390×844 at normal text size; the ordinary regression run keeps 360×800 at 1.3×. Product workflow tests also cover landscape at 1.6× and reduced motion.

The second pass exports to `output/ui-redesign/remaining` with the same command flag. The fixture supplies a local test cache-directory response for the native map plugin when rendering screenshots. No backend records are changed. `test/remaining_ui_test.dart` verifies pending, approved, checked-in, rejected, cancelled and expired reservation screens at 375×812 and 844×390 with 1.6× text and reduced motion, plus offline action availability.

The UX refinement exports to `output/ui-ux-refinement` using the same capture flag. `test/ux_refinement_test.dart` covers direct home actions, duplicate-tap prevention, capacity boundaries, unknown availability, room changes preserving drafts, failure recovery, and the keyboard with enlarged text. Reports also accept a validated initial room from room/booking details. Dates include an explicit year and use a consistent 24-hour schedule. The app viewport is capped at 840 logical pixels on wide screens.

Screenshots are Flutter widget renders with fixture data, not production bookings or device captures. Light theme is the current delivered theme; this pass does not claim a validated dark theme. Runtime backend approval and notification checks remain separate from layout verification.


### Editorial landing-page study — 13 Dec 2026

Home and AI assistant now use bundled DM Serif Display for short display headlines, with Plus Jakarta Sans retained for controls and body copy. Home separates greeting, headline, date and current bookings with more whitespace, keeps search as the main action, and presents assistant access as a quieter text action. Assistant examples use divided rows, with compact unboxed mode information; offline warnings remain explicit. Existing booking actions and approval checks are retained. Font licensing is included in assets/fonts/DMSerifDisplay-OFL.txt. Fixture previews: output/editorial-study/dashboard.png and output/assistant/assistant-start.png.


### App-wide editorial consistency — 13 Dec 2026

Extends the approved Home/Assistant direction to rooms, room and reservation details, bookings, notifications, profile/editing, reports, authentication and picker overlays. Use bundled DM Serif Display at 28px for page introductions and 22px for form sections, reserving 36px for short landing headlines. Functional labels, schedules, status chips and controls retain Plus Jakarta Sans. Main Rooms/Bookings app bars provide room for two title lines under enlarged text; compact operational app bars stay sans-serif.

Shared app-bar controls now match Home's white rounded-square buttons with fine borders and 48px targets. Page introductions omit the redundant brand subtitle; branding lives in Home and authentication. Profile identity and university details use open layout. Notifications have a clear introduction, more spacing, semantic unread dots and a compact Mark all read action. Authentication has editorial headlines; room/time/filter overlays, empty states and booking confirmation share the same typography and neutral surfaces. Existing visit eligibility, offline restrictions, draft retention, submission and approval logic stay in force.

Fixture gallery: output/editorial-all. Export with flutter test --no-pub test/design_system_test.dart test/ux_booking_improvements_test.dart --dart-define=SMARTROOM_CAPTURE_DIR=output/editorial-all. These are rendered widgets with test data.


### Final overlays and Android export — 13 Dec 2026

Confirmation dialogs (discard, cancellation, logout, location and report details) now inherit shared editorial titles and body text. Map room selection, filter confirmation, location recovery and empty-result primary actions use the same ink/coral VoyoAction as Home. Actions retain their existing callbacks and eligibility. All 209 Flutter tests and static analysis pass; 25 overlay/workflow tests also pass with fixture captures in output/editorial-final.

Release command: flutter build apk --release --dart-define-from-file=env.json. Uses the existing local release signing configuration and public Supabase app configuration. Export target: output/release/UTS-SmartRoom-unified.apk.

Release exported and APK signature verified. Packaged font manifest confirms one DM Serif Display family and separate Plus Jakarta Sans weights 400/500/600. Font registration regression test passed. Release metadata and SHA-256 are recorded in output/release/release-info.json.
